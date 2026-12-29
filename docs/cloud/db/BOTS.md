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

- **No loop without an end**: `DelveBot._pick_room` gives a room's id and nothing else. It gave "id|spot" once, and a driver
  that looked for a room of that name stood where he was, found himself arrived, and asked again with no frame between: that
  was QA's stand-still at the crypt's lift cage (it looked as if `_refresh` never returned; each call did, for ever anew).
  Besides that, whoever asks him `STALL_MAX` (60) times while neither his clock, his feet nor the frame has moved is given no
  task and no room more (`stalled`), so any loop round him ends. The floods themselves (his grid, `SiteDungeonWalk`,
  `DungeonPaths`) mark each cell once and cannot run on. BT8.
- **The first fight** (`first_fight` in a row): who it was, the seconds, the share of his health it cost.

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

**Changed 2026-12-23:** a player who solves puts a riddle off when what it needs lies in a room he has not read, and comes
back once he has read it; when nothing else is left he forces or skips it. A row has `puzzles_far` (riddles answered in
another room that he worked) and `own_used` (the thing of its own, OWN.md).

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

## The four settings (dens and holds, 25 kinds, one seed each, 2026-12-22)

| setting | den, steady | den, expert | hold, steady | hold, expert |
|---|---|---|---|---|
| Lantern lit | 25/25, 0 deaths, 1.1 min | 25/25, 0 deaths, 1.1 min | 25/25, 0 deaths, 2.6 min | 25/25, 0 deaths, 2.8 min |
| Wayfarer (default) | 25/25, 3 deaths, 1.4 min | 25/25, 0 deaths, 1.2 min | 25/25, 4 deaths, 3.0 min | 25/25, 0 deaths, 2.9 min |
| Old blood | 23/25, 14 deaths, 1.4 min | 25/25, 0 deaths, 1.2 min | 20/25, 31 deaths, 3.3 min | 25/25, 2 deaths, 3.0 min |
| No quarter | 9/25, 61 deaths, 1.1 min | 24/25, 13 deaths, 1.4 min | 3/25, 71 deaths, 1.9 min | 19/25, 24 deaths, 3.0 min |

What a reader should know: these are bots on a sim clock, one seed a cell, so a single kind's row is a hint and the
column is the finding. The wayfarer den and hold rows were played just before tier 3's halls were thinned (nothing at
tier 1 changed after). At tier 3 the hero is given what a journey would have given him by then (bots.json `fit`: a steel
sword for the starting dagger, armour turning 0.12 more): with the starting gear steady clears almost no delve. Minutes
are of play inside, not counting trips to town, and remain well under the size bands' 30-90 for a delve. Not run on
these numbers: the novice, most deep delves, delves under the three other settings, more than one seed.

### Deep delves (tier 5, wayfarer), a part of the run

The run was cut off when its machine restarted: 20 of 50 runs, 11 kinds. The expert cleared 7 of 9, the steady player
1 of 11, in 11 to 41 minutes. So on the default setting a deep delve is a place for a player who reads tells.

| kind | steady | expert |
|---|---|---|
| barrow | gave up, 4 falls, 12 min | cleared, 0 falls, 29 min |
| beast_nest | gave up, 2 falls, 14 min | cleared, 1 falls, 26 min |
| catacomb | gave up, 2 falls, 31 min | cleared, 0 falls, 27 min |
| cave | gave up, 2 falls, 34 min | cleared, 0 falls, 36 min |
| crypt | gave up, 3 falls, 40 min | cleared, 0 falls, 25 min |
| cult_shrine | cleared, 0 falls, 41 min | cleared, 0 falls, 28 min |
| delve_hold | gave up, 1 falls, 36 min | cleared, 0 falls, 22 min |
| dragon_roost | gave up, 4 falls, 13 min | gave up, 3 falls, 17 min |
| fey_hollow | gave up, 2 falls, 26 min | gave up, 1 falls, 38 min |
| flooded_depth | gave up, 1 falls, 30 min | not run |
| haunted_manor | gave up, 3 falls, 38 min | not run |

## Riddles told elsewhere, before and after (looker, wayfarer, 2026-12-23)

Barrow, mine, crypt and warren, seeds 11 and 12, tier 1. "Before" is 3b64c044e. "After" has the riddles of revision 2 on
the same plans (rooms and foes unmoved; the planner's half of the content floor is not in it). "With the thing" also deals
every plan one thing of its own, by a trial dealer that is not in the tree.

| holds (8 runs) | before | after | with the thing |
|---|---|---|---|
| cleared | 8 | 8 | 8 |
| minutes, median | 4.2 | 4.8 | 4.9 |
| riddles worked a run | 0.25 | 0.88 | 0.75 |
| of these, answered in another room | 0 | 0.62 | 0.50 |
| things of its own used | - | - | 6 of 8 |
| walking / fighting / solving / looking | 27 / 20 / 11 / 28 % | 23 / 19 / 21 / 24 % | 23 / 17 / 22 / 26 % |

Dens: 8 of 8 cleared, median 1.6, 1.6 and 1.7 minutes; no riddle was added to them.

Short of the 12 minutes asked of a hold (INBOX_DB 06:40): the rooms are 5 to 7 here. The run also ends the moment the
place is cleared, so a riddle or a chest left for later is not in the numbers (chests a run fell from 0.8 to 0.5 for this:
a chest with a riddle over it is not opened in passing any more). Never forced or skipped here: every clue was found
first. Delves were not measured; one seed pair and four kinds are a hint, not a finding.

## Results

## The fifteen kinds of place played whole, 25 December 2026

The lead's order: are they good to play? `run_db_fifteen.gd` takes places as they stand in the countries of real seeds (their own size, tier, land and people), up to five of a kind, no two of a kind from one country. The looker plays them (he looks round, reads and tries everything, and mends in the town after a fall), dressed and as strong as `bots.json fit` says for the place's tier. **He is a bot: his minutes are a careful player's who knows the keys, his falls those of one who reads seven tells of ten. No person has been timed.** Buried city: three places only, its land is rare. The blight's heart: from `-blight-odds`, for it stands in no country without its odds.

**Before and after the same day's mending** (73 places each):

| Tier and size | Places | Cleared before | after | Without a fall before | after | Falls to the lord before | after | to others before | after |
|---|---|---|---|---|---|---|---|---|---|
| 1, den | 3 | 3 | 3 | 3 | 3 | 0 | 0 | 0 | 0 |
| 1, hold | 19 | 19 | 19 | 16 | 16 | 3 | 3 | 0 | 0 |
| 2, hold | 23 | 14 | 22 | 2 | 11 | 31 | 10 | 21 | 4 |
| 3, delve | 28 | 14 | 21 | 5 | 10 | 32 | 16 | 32 | 20 |

What was mended: a lord's stroke weighs two plain blows at the most, whatever else is against the hero (it reached 81 of 100 health); dwellers and lords grow from tier to tier by a slope, where there was a cliff between 1 and 2.

**After, by place:**

| Place | Cleared | Falls in all | Minutes, mean (from, to) | Draughts and dressings used | Things carried home | Riddles solved | Rooms seen |
|---|---|---|---|---|---|---|---|
| abandoned_mine | 5 of 5 | 2 | 17 (10 to 24) | 13.6 | 31 | 2.0 | 90 of 90 |
| cave_mouth | 5 of 5 | 1 | 11 (5 to 14) | 9.6 | 20 | 1.6 | 56 of 59 |
| ice_cave | 5 of 5 | 6 | 22 (13 to 30) | 23.2 | 32 | 2.6 | 89 of 92 |
| lava_tube | 4 of 5 | 5 | 20 (6 to 35) | 21.8 | 26 | 3.2 | 84 of 87 |
| sunken_temple | 5 of 5 | 2 | 18 (12 to 23) | 16.8 | 32 | 2.6 | 93 of 94 |
| overgrown_ziggurat | 5 of 5 | 3 | 14 (2 to 27) | 17.6 | 22 | 1.4 | 63 of 65 |
| sacrificial_altar | 4 of 5 | 6 | 18 (1 to 38) | 20.2 | 26 | 2.4 | 72 of 73 |
| buried_city | 3 of 3 | 0 | 16 (11 to 23) | 11.3 | 30 | 2.7 | 53 of 53 |
| crypt | 5 of 5 | 3 | 19 (4 to 32) | 17.8 | 24 | 2.6 | 80 of 82 |
| ossuary | 4 of 5 | 6 | 17 (7 to 32) | 20.8 | 26 | 2.0 | 74 of 83 |
| barrow | 4 of 5 | 8 | 20 (8 to 38) | 21.0 | 24 | 2.6 | 80 of 84 |
| sinkhole | 5 of 5 | 2 | 14 (7 to 28) | 13.8 | 22 | 2.0 | 68 of 72 |
| geode_grotto | 3 of 5 | 6 | 20 (8 to 33) | 25.2 | 25 | 2.2 | 76 of 79 |
| blight_heart | 4 of 5 | 1 | 13 (8 to 19) | 13.6 | 24 | 2.4 | 71 of 72 |
| necromancer_tower | 4 of 5 | 2 | 20 (8 to 39) | 15.6 | 16 | 2.2 | 83 of 83 |

- **Not cleared, eight of 73:** seven were given up after falls: ossuary, barrow (kurgan guardians, three at a time), two geodes (crystal golems, the drake), lava tube (three fire elementals), altar (the hierophant), blight (at a pack, after one fall). All but the blight are tier 3. In the eighth, a tower of nine levels, the bot did not climb the stair again after a fall; the way was open.
- **No kind is only a corridor with foes:** every kind has riddles solved (1.4 to 3.2 a place), things found, and nearly every room seen.
- **Where a place's time goes** (seconds, mean): walking 393, riddles 186, fighting 177, looking 163, waiting 57, mending 31, using 29.
- **Not measured:** the hero five levels on (the bots know gear and Vigor by tier, not levels; below stands the one two tiers better dressed), and dull stretches, which a bot does not feel.

**The same 73 places by a better dressed hero, and once more after the evening's rule** (`--on=2`: gear and Vigor of two tiers up; it was run on batch 9, the morning's run on the tree just before it, the last on batch 10 with `claude/cloud-db-worth`):

| Tier and size | Places | Hero and state | Cleared | Without a fall | Falls to the lord | to others | Minutes | Draughts and dressings |
|---|---|---|---|---|---|---|---|---|
| 1, den | 3 | fit for the tier, in the morning | 3 | 3 | 0 | 0 | 2.4 | 4.0 |
| 1, den | 3 | fit for the tier, after "two at once" | 3 | 3 | 0 | 0 | 2.4 | 4.0 |
| 1, den | 3 | two tiers better dressed (batch 9) | 3 | 3 | 0 | 0 | 2.1 | 1.3 |
| 1, hold | 19 | fit for the tier, in the morning | 19 | 16 | 3 | 0 | 8.4 | 7.1 |
| 1, hold | 19 | fit for the tier, after "two at once" | 19 | 16 | 3 | 0 | 8.4 | 7.1 |
| 1, hold | 19 | two tiers better dressed (batch 9) | 19 | 18 | 1 | 0 | 8.1 | 5.6 |
| 2, hold | 23 | fit for the tier, in the morning | 22 | 11 | 10 | 4 | 13.9 | 15.4 |
| 2, hold | 23 | fit for the tier, after "two at once" | 23 | 10 | 12 | 4 | 13.6 | 14.5 |
| 2, hold | 23 | two tiers better dressed (batch 9) | 23 | 22 | 0 | 1 | 12.2 | 11.6 |
| 3, delve | 28 | fit for the tier, in the morning | 21 | 10 | 16 | 20 | 27.6 | 28.1 |
| 3, delve | 28 | fit for the tier, after "two at once" | 22 | 13 | 19 | 6 | 27.2 | 26.6 |
| 3, delve | 28 | two tiers better dressed (batch 9) | 25 | 20 | 4 | 7 | 25.1 | 25.0 |
| all | 73 | fit for the tier, in the morning | 65 | 40 | 29 | 24 | 17.2 | 17.6 |
| all | 73 | fit for the tier, after "two at once" | 67 | 42 | 34 | 10 | 17.0 | 16.8 |
| all | 73 | two tiers better dressed (batch 9) | 70 | 63 | 5 | 8 | 15.6 | 14.8 |

- **Two tiers of gear are the whole difference** between eleven tier 2 holds of twenty-three without a fall and twenty-two. A place does not wait to be harder for him: whoever comes back better dressed walks through.
- **Two places beat both heroes** (a lava tube, an ossuary), each time by three at once of those who take all the tier allows: fire elementals, a kurgan's guardians. So of dwellers a full hall of whom takes nine tenths of the tier's measure, one less than a full hall stands in a pack (`site_rules.json` `crowd`, `DelveNumbers.crowd`, test_db_bosses_unit BU18). Falls to packs in tier 3 delves: 20, then 6. The lava tube is cleared now without a fall; in the ossuary he reaches its lady.
- **What is left are the lords of tier 3:** 19 falls in 28 delves for the hero who just fits, 4 for the better dressed. He comes to them with an empty bag. Left as it is: gear and what he brings down are the answer. (Whether the words at each of these mouths warned him was not looked at.)
- **Not cleared at the end, six of 73:** crypt, ossuary, two geodes, altar, each at its lord; in a tower of nine levels the bot did not climb the stair again after a fall.
- **Money:** a den brings him 50 coppers, a hold 107 to 117, a delve 211 (rooms, hoard, bounty and small thanks; nothing sold).

## Holds on 25 December 2026: every kind, one place each

Tree: `claude/cloud-db-two6` 9bd35ba31 (geode and blight in it). Seed 11, tier 1, the bots with weapon and armour, a sim clock. **One seed a kind: a row says how this place went, not what the kind is worth.** The bots know the keys and solve at the bot's pace; no person has been timed.

- **The looker (he looks round, reads and tries everything): 7.7 minutes in the mean, 4.6 to 10.7; the band asks for 10 to 30, 12 are meant.** 2 of 27 are in the band. All 27 cleared, 3 falls.
- The steady player: 5.3 minutes, 26 of 27 cleared, 4 falls.
- Where the looker's time goes, seconds a hold: walk 124, look 108, solve 107, fight 69, wait 34, mend 12, use 10.
- Places where he solved one riddle: 6.2 minutes (10 places); two: 8.5 (16). The larger ones also have more rooms, so not all of the difference is the riddle's.

| Kind | Looker, min | Steady, min | Rooms seen | Riddles | Falls (looker) |
|---|---|---|---|---|---|
| ice_cavern | 4.6 | 3.8 | 6 of 8 | 1 | 0 |
| siege_tunnel | 5.2 | 4.9 | 10 of 11 | 1 | 0 |
| barrow | 5.8 | 4.7 | 9 of 10 | 1 | 1 |
| cave | 5.9 | 4.5 | 10 of 11 | 1 | 0 |
| dragon_roost | 5.9 | 4.1 | 6 of 8 | 1 | 0 |
| lair | 6.1 | 2.8 | 7 of 8 | 2 | 0 |
| beast_nest | 6.3 | 3.9 | 7 of 7 | 2 | 0 |
| fey_hollow | 6.4 | 4.1 | 6 of 9 | 1 | 0 |
| smugglers_cove | 6.4 | 4.7 | 9 of 10 | 1 | 0 |
| blight | 6.7 | 8.0 (gave_up) | 10 of 12 | 1 | 0 |
| catacomb | 6.7 | 3.9 | 8 of 8 | 2 | 0 |
| ruin_hideout | 7.1 | 5.3 | 8 of 9 | 1 | 1 |
| warren | 7.3 | 5.0 | 9 of 9 | 2 | 0 |
| sunken_temple | 7.7 | 5.1 | 10 of 10 | 2 | 0 |
| spire | 8.0 | 5.5 | 10 of 10 | 1 | 0 |
| oubliette | 8.2 | 5.2 | 8 of 8 | 2 | 0 |
| mine | 8.3 | 5.6 | 10 of 11 | 2 | 0 |
| delve_hold | 8.9 | 6.1 | 10 of 10 | 2 | 0 |
| insect_hive | 8.9 | 5.4 | 13 of 13 | 2 | 1 |
| cult_shrine | 9.0 | 6.1 | 12 of 12 | 2 | 0 |
| geode | 9.2 | 9.6 | 10 of 10 | 2 | 0 |
| lava_depth | 9.5 | 6.2 | 10 of 10 | 2 | 0 |
| sewer | 9.8 | 5.9 | 12 of 12 | 0 | 0 |
| vault_library | 9.8 | 5.3 | 7 of 8 | 2 | 0 |
| flooded_depth | 9.9 | 6.0 | 12 of 12 | 2 | 0 |
| crypt | 10.2 | 5.5 | 10 of 11 | 2 | 0 |
| haunted_manor | 10.7 | 5.9 | 13 of 13 | 2 | 0 |

<!-- bots:results -->
Run: mode `full`, 150 runs, delve setting `wayfarer`, 25 kinds, sizes den, hold, delve, deep_delve.

### Per skill

| skill | runs | cleared | deaths | mean min | supplies used | puzzles skipped | bosses slain | untold deaths |
|---|---|---|---|---|---|---|---|---|
| steady | 75 | 65 | 46 | 6.7 | 810 | 13 | 65 of 75 | 0 |
| expert | 75 | 75 | 1 | 5.1 | 419 | 7 | 75 of 75 | 0 |

### Bands (the CI rules, applied to this run)

All bands kept.

### Every run

| kind | size | tier | skill | cleared | min | deaths | back up | supplies used/found | dead ends (longest) | revisits/seen | empty in a row | puzzles solved/forced/skipped | boss reached/slain | loot (chests + kills) | untold hits |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| barrow | den | 1 | expert | yes | 1.2 | 0 | 0 | 2/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| barrow | den | 1 | steady | yes | 1.5 | 1 | 0 | 3/3 | 0 (0) | 5/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 3 | 0 |
| barrow | hold | 1 | expert | yes | 2.5 | 0 | 0 | 2/3 | 0 (0) | 2/7 | 0 | 0/0/0 of 0 | yes/yes | 0 + 9 | 0 |
| barrow | hold | 1 | steady | yes | 5.0 | 1 | 1 | 12/3 | 0 (0) | 20/7 | 0 | 0/0/0 of 0 | yes/yes | 1 + 9 | 0 |
| barrow | delve | 3 | expert | yes | 15.8 | 0 | 1 | 17/7 | 0 (0) | 34/22 | 1 | 1/0/0 of 1 | no/yes | 4 + 38 | 0 |
| barrow | delve | 3 | steady | no (gave_up) | 22.9 | 3 | 4 | 34/7 | 0 (0) | 69/22 | 1 | 1/0/0 of 1 | yes/no | 3 + 37 | 0 |
| beast_nest | den | 1 | expert | yes | 1.4 | 0 | 0 | 1/3 | 0 (0) | 2/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| beast_nest | den | 1 | steady | yes | 1.4 | 0 | 0 | 3/3 | 0 (0) | 2/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| beast_nest | hold | 1 | expert | yes | 2.1 | 0 | 0 | 2/3 | 0 (0) | 2/4 | 0 | 0/0/0 of 0 | yes/yes | 2 + 4 | 0 |
| beast_nest | hold | 1 | steady | yes | 2.9 | 1 | 0 | 8/3 | 0 (0) | 4/5 | 0 | 1/0/0 of 1 | yes/yes | 3 + 4 | 0 |
| beast_nest | delve | 3 | expert | yes | 7.4 | 0 | 0 | 12/7 | 0 (0) | 3/11 | 0 | 1/0/0 of 1 | yes/yes | 1 + 20 | 0 |
| beast_nest | delve | 3 | steady | no (gave_up) | 18.9 | 5 | 2 | 20/7 | 0 (0) | 54/10 | 0 | 0/0/1 of 1 | yes/no | 0 + 14 | 0 |
| catacomb | den | 1 | expert | yes | 1.0 | 0 | 0 | 2/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| catacomb | den | 1 | steady | yes | 2.4 | 1 | 1 | 11/3 | 0 (0) | 6/2 | 0 | 0/0/0 of 0 | yes/yes | 1 + 3 | 0 |
| catacomb | hold | 1 | expert | yes | 2.6 | 0 | 0 | 1/3 | 0 (0) | 12/6 | 0 | 1/0/0 of 1 | yes/yes | 1 + 7 | 0 |
| catacomb | hold | 1 | steady | yes | 2.6 | 0 | 0 | 6/3 | 0 (0) | 12/6 | 0 | 1/0/0 of 1 | yes/yes | 1 + 7 | 0 |
| catacomb | delve | 3 | expert | yes | 9.6 | 0 | 0 | 14/7 | 0 (0) | 19/20 | 1 | 1/0/0 of 1 | yes/yes | 2 + 24 | 0 |
| catacomb | delve | 3 | steady | yes | 15.4 | 2 | 3 | 26/7 | 0 (0) | 69/20 | 1 | 0/0/1 of 1 | yes/yes | 3 + 24 | 0 |
| cave | den | 1 | expert | yes | 0.5 | 0 | 0 | 1/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| cave | den | 1 | steady | yes | 0.6 | 0 | 0 | 2/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| cave | hold | 1 | expert | yes | 2.4 | 0 | 0 | 2/3 | 0 (0) | 6/5 | 0 | 1/0/0 of 1 | yes/yes | 1 + 6 | 0 |
| cave | hold | 1 | steady | yes | 2.6 | 0 | 0 | 4/3 | 0 (0) | 2/5 | 0 | 1/0/0 of 1 | yes/yes | 1 + 6 | 0 |
| cave | delve | 3 | expert | yes | 9.6 | 0 | 0 | 7/7 | 0 (0) | 18/22 | 0 | 1/0/1 of 2 | yes/yes | 5 + 34 | 0 |
| cave | delve | 3 | steady | yes | 9.2 | 0 | 0 | 8/7 | 0 (0) | 16/22 | 0 | 1/0/1 of 2 | yes/yes | 5 + 34 | 0 |
| crypt | den | 1 | expert | yes | 1.0 | 0 | 0 | 1/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| crypt | den | 1 | steady | yes | 1.0 | 0 | 0 | 1/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| crypt | hold | 1 | expert | yes | 3.1 | 0 | 0 | 3/3 | 0 (0) | 8/6 | 0 | 0/0/1 of 1 | yes/yes | 1 + 7 | 0 |
| crypt | hold | 1 | steady | yes | 3.1 | 0 | 0 | 8/3 | 0 (0) | 4/6 | 0 | 0/0/1 of 1 | yes/yes | 1 + 7 | 0 |
| crypt | delve | 3 | expert | yes | 14.6 | 0 | 0 | 14/7 | 0 (0) | 32/25 | 1 | 2/0/1 of 3 | yes/yes | 6 + 31 | 0 |
| crypt | delve | 3 | steady | no (gave_up) | 26.8 | 3 | 4 | 34/7 | 0 (0) | 82/23 | 1 | 0/1/1 of 2 | yes/no | 5 + 33 | 0 |
| cult_shrine | den | 1 | expert | yes | 1.4 | 0 | 0 | 2/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 4 | 0 |
| cult_shrine | den | 1 | steady | yes | 1.5 | 0 | 0 | 8/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 4 | 0 |
| cult_shrine | hold | 1 | expert | yes | 5.9 | 0 | 1 | 9/3 | 0 (0) | 22/7 | 0 | 0/0/0 of 0 | yes/yes | 0 + 9 | 0 |
| cult_shrine | hold | 1 | steady | yes | 6.3 | 1 | 2 | 14/3 | 0 (0) | 27/7 | 0 | 0/0/0 of 0 | yes/yes | 1 + 9 | 0 |
| cult_shrine | delve | 3 | expert | yes | 10.1 | 0 | 0 | 10/7 | 0 (0) | 17/17 | 0 | 2/0/1 of 3 | yes/yes | 4 + 31 | 0 |
| cult_shrine | delve | 3 | steady | no (gave_up) | 25.1 | 5 | 2 | 21/7 | 0 (0) | 78/17 | 0 | 2/0/1 of 3 | yes/no | 4 + 28 | 0 |
| delve_hold | den | 1 | expert | yes | 1.3 | 0 | 0 | 0/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| delve_hold | den | 1 | steady | yes | 1.1 | 0 | 0 | 0/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| delve_hold | hold | 1 | expert | yes | 3.6 | 0 | 0 | 5/3 | 0 (0) | 6/6 | 0 | 1/0/0 of 1 | yes/yes | 1 + 8 | 0 |
| delve_hold | hold | 1 | steady | yes | 3.4 | 0 | 0 | 6/3 | 0 (0) | 6/6 | 0 | 1/0/0 of 1 | yes/yes | 1 + 8 | 0 |
| delve_hold | delve | 3 | expert | yes | 15.3 | 1 | 1 | 14/7 | 0 (0) | 26/17 | 0 | 1/1/0 of 2 | yes/yes | 4 + 33 | 0 |
| delve_hold | delve | 3 | steady | yes | 21.1 | 3 | 2 | 24/7 | 0 (0) | 56/16 | 0 | 1/1/0 of 2 | yes/yes | 3 + 34 | 0 |
| dragon_roost | den | 1 | expert | yes | 1.2 | 0 | 0 | 1/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| dragon_roost | den | 1 | steady | yes | 1.8 | 0 | 0 | 4/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| dragon_roost | hold | 1 | expert | yes | 2.4 | 0 | 0 | 2/3 | 0 (0) | 1/4 | 0 | 0/0/0 of 0 | yes/yes | 2 + 3 | 0 |
| dragon_roost | hold | 1 | steady | yes | 2.1 | 0 | 0 | 2/3 | 0 (0) | 2/4 | 0 | 0/0/0 of 0 | yes/yes | 1 + 3 | 0 |
| dragon_roost | delve | 3 | expert | yes | 10.9 | 0 | 2 | 19/7 | 0 (0) | 19/13 | 0 | 3/0/0 of 3 | yes/yes | 2 + 15 | 0 |
| dragon_roost | delve | 3 | steady | no (gave_up) | 16.0 | 3 | 4 | 29/7 | 0 (0) | 42/10 | 0 | 2/0/0 of 2 | no/no | 1 + 13 | 0 |
| fey_hollow | den | 1 | expert | yes | 0.8 | 0 | 0 | 1/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| fey_hollow | den | 1 | steady | yes | 0.7 | 0 | 0 | 0/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| fey_hollow | hold | 1 | expert | yes | 2.6 | 0 | 0 | 3/3 | 0 (0) | 3/5 | 0 | 1/0/0 of 1 | yes/yes | 3 + 5 | 0 |
| fey_hollow | hold | 1 | steady | yes | 1.6 | 0 | 0 | 3/3 | 0 (0) | 2/4 | 0 | 0/0/0 of 0 | yes/yes | 1 + 4 | 0 |
| fey_hollow | delve | 3 | expert | yes | 7.4 | 0 | 0 | 7/7 | 0 (0) | 5/15 | 0 | 2/0/0 of 2 | yes/yes | 3 + 23 | 0 |
| fey_hollow | delve | 3 | steady | yes | 8.4 | 1 | 0 | 11/7 | 0 (0) | 15/14 | 0 | 2/0/0 of 2 | yes/yes | 2 + 22 | 0 |
| flooded_depth | den | 1 | expert | yes | 1.5 | 0 | 0 | 3/3 | 0 (0) | 1/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 4 | 0 |
| flooded_depth | den | 1 | steady | yes | 2.2 | 1 | 0 | 7/3 | 0 (0) | 3/3 | 0 | 1/0/0 of 1 | yes/yes | 2 + 4 | 0 |
| flooded_depth | hold | 1 | expert | yes | 5.3 | 0 | 0 | 6/3 | 0 (0) | 6/5 | 0 | 1/0/0 of 1 | yes/yes | 2 + 7 | 0 |
| flooded_depth | hold | 1 | steady | yes | 3.8 | 0 | 0 | 6/3 | 0 (0) | 9/6 | 0 | 1/0/0 of 1 | yes/yes | 2 + 7 | 0 |
| flooded_depth | delve | 3 | expert | yes | 16.2 | 0 | 2 | 23/7 | 0 (1) | 43/22 | 1 | 2/0/0 of 2 | yes/yes | 4 + 32 | 0 |
| flooded_depth | delve | 3 | steady | no (gave_up) | 26.4 | 3 | 4 | 32/7 | 0 (1) | 87/22 | 1 | 2/0/0 of 2 | yes/no | 4 + 32 | 0 |
| haunted_manor | den | 1 | expert | yes | 2.0 | 0 | 0 | 4/3 | 0 (0) | 3/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 6 | 0 |
| haunted_manor | den | 1 | steady | yes | 1.6 | 0 | 0 | 4/3 | 0 (0) | 2/2 | 0 | 0/0/0 of 0 | no/yes | 0 + 4 | 0 |
| haunted_manor | hold | 1 | expert | yes | 3.8 | 0 | 0 | 6/3 | 0 (0) | 5/6 | 0 | 1/0/0 of 1 | yes/yes | 2 + 7 | 0 |
| haunted_manor | hold | 1 | steady | yes | 3.8 | 0 | 0 | 7/3 | 0 (0) | 5/6 | 0 | 1/0/0 of 1 | yes/yes | 2 + 7 | 0 |
| haunted_manor | delve | 3 | expert | yes | 16.1 | 0 | 1 | 16/7 | 0 (0) | 30/18 | 0 | 2/0/0 of 2 | yes/yes | 3 + 30 | 0 |
| haunted_manor | delve | 3 | steady | no (gave_up) | 24.4 | 3 | 4 | 34/7 | 0 (0) | 67/18 | 0 | 2/0/0 of 2 | yes/no | 3 + 28 | 0 |
| ice_cavern | den | 1 | expert | yes | 2.1 | 0 | 0 | 2/3 | 0 (0) | 4/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 6 | 0 |
| ice_cavern | den | 1 | steady | yes | 2.1 | 0 | 0 | 6/3 | 0 (0) | 2/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 6 | 0 |
| ice_cavern | hold | 1 | expert | yes | 3.9 | 0 | 0 | 5/3 | 0 (0) | 7/6 | 0 | 1/0/0 of 1 | yes/yes | 2 + 8 | 0 |
| ice_cavern | hold | 1 | steady | yes | 3.6 | 0 | 0 | 6/3 | 0 (0) | 7/6 | 0 | 1/0/0 of 1 | yes/yes | 2 + 8 | 0 |
| ice_cavern | delve | 3 | expert | yes | 15.4 | 0 | 1 | 15/7 | 0 (0) | 25/23 | 1 | 2/0/0 of 2 | yes/yes | 4 + 33 | 0 |
| ice_cavern | delve | 3 | steady | no (gave_up) | 18.9 | 2 | 5 | 31/4 | 0 (0) | 47/17 | 1 | 2/0/0 of 2 | no/no | 4 + 30 | 0 |
| insect_hive | den | 1 | expert | yes | 0.8 | 0 | 0 | 2/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| insect_hive | den | 1 | steady | yes | 0.8 | 0 | 0 | 2/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| insect_hive | hold | 1 | expert | yes | 2.6 | 0 | 0 | 3/3 | 0 (0) | 2/7 | 0 | 1/0/0 of 1 | yes/yes | 0 + 7 | 0 |
| insect_hive | hold | 1 | steady | yes | 2.8 | 0 | 0 | 7/3 | 0 (0) | 4/7 | 0 | 1/0/0 of 1 | yes/yes | 2 + 7 | 0 |
| insect_hive | delve | 3 | expert | yes | 8.4 | 0 | 0 | 12/7 | 0 (0) | 18/22 | 1 | 2/0/0 of 2 | yes/yes | 4 + 22 | 0 |
| insect_hive | delve | 3 | steady | yes | 9.8 | 0 | 1 | 16/7 | 0 (0) | 25/22 | 1 | 0/0/3 of 3 | yes/yes | 4 + 20 | 0 |
| lair | den | 1 | expert | yes | 1.2 | 0 | 0 | 0/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| lair | den | 1 | steady | yes | 1.3 | 0 | 0 | 2/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| lair | hold | 1 | expert | yes | 1.8 | 0 | 0 | 3/3 | 0 (0) | 1/4 | 0 | 0/0/0 of 0 | yes/yes | 0 + 4 | 0 |
| lair | hold | 1 | steady | yes | 1.7 | 0 | 0 | 5/3 | 0 (0) | 1/4 | 0 | 0/0/0 of 0 | yes/yes | 0 + 4 | 0 |
| lair | delve | 3 | expert | yes | 5.1 | 0 | 0 | 6/7 | 0 (0) | 7/11 | 0 | 0/1/0 of 1 | yes/yes | 1 + 14 | 0 |
| lair | delve | 3 | steady | yes | 7.2 | 1 | 0 | 13/7 | 0 (0) | 16/11 | 0 | 0/1/0 of 1 | yes/yes | 1 + 14 | 0 |
| lava_depth | den | 1 | expert | yes | 1.4 | 0 | 0 | 0/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 4 | 0 |
| lava_depth | den | 1 | steady | yes | 2.0 | 0 | 0 | 8/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 4 | 0 |
| lava_depth | hold | 1 | expert | yes | 2.5 | 0 | 0 | 5/3 | 0 (0) | 3/5 | 0 | 0/0/0 of 0 | yes/yes | 1 + 7 | 0 |
| lava_depth | hold | 1 | steady | yes | 2.5 | 0 | 0 | 6/3 | 0 (0) | 3/5 | 0 | 0/0/0 of 0 | yes/yes | 1 + 7 | 0 |
| lava_depth | delve | 3 | expert | yes | 10.9 | 0 | 0 | 14/7 | 0 (0) | 20/17 | 0 | 2/0/0 of 2 | yes/yes | 3 + 29 | 0 |
| lava_depth | delve | 3 | steady | no (gave_up) | 20.8 | 2 | 5 | 34/7 | 0 (0) | 57/17 | 0 | 1/0/1 of 2 | yes/no | 3 + 28 | 0 |
| mine | den | 1 | expert | yes | 1.1 | 0 | 0 | 1/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| mine | den | 1 | steady | yes | 1.2 | 0 | 0 | 2/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| mine | hold | 1 | expert | yes | 3.3 | 0 | 0 | 3/3 | 0 (0) | 11/7 | 0 | 0/0/0 of 0 | yes/yes | 0 + 9 | 0 |
| mine | hold | 1 | steady | yes | 3.3 | 0 | 0 | 5/3 | 0 (0) | 11/7 | 0 | 0/0/0 of 0 | yes/yes | 0 + 9 | 0 |
| mine | delve | 3 | expert | yes | 14.1 | 0 | 2 | 22/7 | 0 (0) | 27/18 | 0 | 2/0/0 of 2 | no/yes | 2 + 33 | 0 |
| mine | delve | 3 | steady | yes | 16.1 | 0 | 4 | 34/7 | 0 (0) | 41/19 | 0 | 2/0/0 of 2 | yes/yes | 2 + 35 | 0 |
| oubliette | den | 1 | expert | yes | 0.7 | 0 | 0 | 0/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| oubliette | den | 1 | steady | yes | 0.8 | 0 | 0 | 0/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| oubliette | hold | 1 | expert | yes | 2.5 | 0 | 0 | 5/3 | 0 (0) | 0/5 | 0 | 0/0/0 of 0 | yes/yes | 0 + 7 | 0 |
| oubliette | hold | 1 | steady | yes | 3.6 | 0 | 1 | 8/3 | 0 (0) | 6/5 | 0 | 0/0/0 of 0 | yes/yes | 1 + 7 | 0 |
| oubliette | delve | 3 | expert | yes | 10.7 | 0 | 0 | 13/7 | 0 (0) | 26/18 | 0 | 1/1/0 of 2 | no/yes | 5 + 33 | 0 |
| oubliette | delve | 3 | steady | yes | 13.2 | 0 | 2 | 23/7 | 0 (0) | 33/18 | 0 | 1/1/0 of 2 | no/yes | 5 + 33 | 0 |
| ruin_hideout | den | 1 | expert | yes | 1.2 | 0 | 0 | 2/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| ruin_hideout | den | 1 | steady | yes | 1.3 | 0 | 0 | 3/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| ruin_hideout | hold | 1 | expert | yes | 4.5 | 0 | 0 | 4/3 | 0 (0) | 9/8 | 0 | 0/0/0 of 0 | yes/yes | 2 + 8 | 0 |
| ruin_hideout | hold | 1 | steady | yes | 4.6 | 0 | 0 | 6/3 | 0 (0) | 7/8 | 0 | 1/0/0 of 1 | yes/yes | 2 + 8 | 0 |
| ruin_hideout | delve | 3 | expert | yes | 11.8 | 0 | 0 | 10/7 | 0 (0) | 34/22 | 0 | 3/0/0 of 3 | yes/yes | 4 + 23 | 0 |
| ruin_hideout | delve | 3 | steady | yes | 11.1 | 0 | 0 | 14/7 | 0 (0) | 23/22 | 0 | 3/0/0 of 3 | yes/yes | 4 + 23 | 0 |
| sewer | den | 1 | expert | yes | 1.1 | 0 | 0 | 0/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| sewer | den | 1 | steady | yes | 0.9 | 0 | 0 | 1/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| sewer | hold | 1 | expert | yes | 2.1 | 0 | 0 | 0/3 | 0 (0) | 7/5 | 0 | 0/0/0 of 0 | yes/yes | 0 + 5 | 0 |
| sewer | hold | 1 | steady | yes | 1.7 | 0 | 0 | 2/3 | 0 (0) | 1/5 | 0 | 0/0/0 of 0 | yes/yes | 0 + 5 | 0 |
| sewer | delve | 3 | expert | yes | 10.1 | 0 | 0 | 12/7 | 0 (0) | 18/21 | 0 | 2/0/0 of 2 | yes/yes | 4 + 31 | 1 |
| sewer | delve | 3 | steady | yes | 10.7 | 0 | 1 | 19/7 | 0 (0) | 23/21 | 0 | 2/0/0 of 2 | yes/yes | 4 + 30 | 0 |
| siege_tunnel | den | 1 | expert | yes | 0.9 | 0 | 0 | 1/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| siege_tunnel | den | 1 | steady | yes | 1.3 | 0 | 0 | 4/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| siege_tunnel | hold | 1 | expert | yes | 2.2 | 0 | 0 | 1/3 | 0 (0) | 5/5 | 0 | 0/0/0 of 0 | yes/yes | 0 + 6 | 0 |
| siege_tunnel | hold | 1 | steady | yes | 2.5 | 1 | 0 | 8/3 | 0 (0) | 12/5 | 0 | 0/0/0 of 0 | yes/yes | 1 + 6 | 0 |
| siege_tunnel | delve | 3 | expert | yes | 12.6 | 0 | 0 | 12/7 | 0 (0) | 22/21 | 0 | 1/0/0 of 1 | yes/yes | 5 + 32 | 0 |
| siege_tunnel | delve | 3 | steady | yes | 15.5 | 0 | 2 | 22/7 | 0 (0) | 39/20 | 0 | 0/0/0 of 0 | yes/yes | 4 + 32 | 0 |
| smugglers_cove | den | 1 | expert | yes | 0.9 | 0 | 0 | 1/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 1 | 0 |
| smugglers_cove | den | 1 | steady | yes | 0.9 | 0 | 0 | 3/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 1 | 0 |
| smugglers_cove | hold | 1 | expert | yes | 3.1 | 0 | 0 | 2/3 | 0 (0) | 5/6 | 0 | 1/0/0 of 1 | yes/yes | 2 + 8 | 0 |
| smugglers_cove | hold | 1 | steady | yes | 2.9 | 0 | 0 | 6/3 | 0 (0) | 6/6 | 0 | 1/0/0 of 1 | yes/yes | 2 + 8 | 0 |
| smugglers_cove | delve | 3 | expert | yes | 8.9 | 0 | 0 | 10/7 | 0 (0) | 16/17 | 0 | 1/0/0 of 1 | yes/yes | 4 + 25 | 0 |
| smugglers_cove | delve | 3 | steady | yes | 11.6 | 0 | 1 | 16/7 | 0 (0) | 27/17 | 0 | 1/0/0 of 1 | yes/yes | 5 + 25 | 0 |
| spire | den | 1 | expert | yes | 1.3 | 0 | 0 | 0/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 5 | 0 |
| spire | den | 1 | steady | yes | 2.2 | 0 | 0 | 8/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 5 | 0 |
| spire | hold | 1 | expert | yes | 2.1 | 0 | 0 | 1/7 | 0 (0) | 1/6 | 0 | 0/0/0 of 0 | yes/yes | 0 + 5 | 0 |
| spire | hold | 1 | steady | yes | 2.0 | 0 | 0 | 3/7 | 0 (0) | 1/6 | 0 | 0/0/0 of 0 | yes/yes | 0 + 5 | 0 |
| spire | delve | 3 | expert | yes | 9.4 | 0 | 0 | 8/19 | 0 (0) | 10/20 | 0 | 2/0/0 of 2 | yes/yes | 5 + 15 | 0 |
| spire | delve | 3 | steady | yes | 8.3 | 0 | 0 | 16/19 | 0 (0) | 7/19 | 0 | 2/0/0 of 2 | yes/yes | 4 + 15 | 0 |
| sunken_temple | den | 1 | expert | yes | 1.1 | 0 | 0 | 1/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 1 |
| sunken_temple | den | 1 | steady | yes | 1.1 | 0 | 0 | 4/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| sunken_temple | hold | 1 | expert | yes | 2.0 | 0 | 0 | 1/3 | 0 (0) | 5/5 | 0 | 0/0/0 of 0 | yes/yes | 0 + 6 | 0 |
| sunken_temple | hold | 1 | steady | yes | 1.8 | 0 | 0 | 2/3 | 0 (0) | 3/5 | 0 | 0/0/0 of 0 | yes/yes | 0 + 6 | 0 |
| sunken_temple | delve | 3 | expert | yes | 9.9 | 0 | 0 | 8/7 | 0 (0) | 23/18 | 1 | 1/0/1 of 2 | no/yes | 3 + 27 | 0 |
| sunken_temple | delve | 3 | steady | yes | 11.6 | 0 | 1 | 19/7 | 0 (0) | 32/18 | 1 | 0/1/1 of 2 | no/yes | 3 + 28 | 0 |
| vault_library | den | 1 | expert | yes | 1.1 | 0 | 0 | 0/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| vault_library | den | 1 | steady | yes | 1.1 | 0 | 0 | 3/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| vault_library | hold | 1 | expert | yes | 2.5 | 0 | 0 | 1/3 | 0 (0) | 7/5 | 0 | 1/0/0 of 1 | no/yes | 1 + 5 | 0 |
| vault_library | hold | 1 | steady | yes | 2.2 | 0 | 0 | 4/3 | 0 (0) | 5/5 | 0 | 0/1/0 of 1 | no/yes | 1 + 5 | 0 |
| vault_library | delve | 3 | expert | yes | 9.2 | 0 | 0 | 9/7 | 0 (0) | 12/21 | 1 | 1/0/1 of 2 | yes/yes | 2 + 20 | 0 |
| vault_library | delve | 3 | steady | no (gave_up) | 15.0 | 3 | 4 | 26/4 | 0 (0) | 58/11 | 1 | 0/0/1 of 1 | no/no | 1 + 9 | 0 |
| warren | den | 1 | expert | yes | 1.0 | 0 | 0 | 0/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| warren | den | 1 | steady | yes | 1.0 | 0 | 0 | 2/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| warren | hold | 1 | expert | yes | 1.9 | 0 | 0 | 0/3 | 0 (0) | 5/5 | 0 | 0/0/0 of 0 | yes/yes | 0 + 4 | 0 |
| warren | hold | 1 | steady | yes | 1.5 | 0 | 0 | 1/3 | 0 (0) | 1/5 | 0 | 0/0/0 of 0 | yes/yes | 0 + 4 | 0 |
| warren | delve | 3 | expert | yes | 9.4 | 0 | 0 | 12/7 | 0 (0) | 27/20 | 1 | 1/0/1 of 2 | yes/yes | 4 + 30 | 0 |
| warren | delve | 3 | steady | yes | 11.5 | 0 | 1 | 18/7 | 0 (0) | 32/20 | 1 | 1/0/1 of 2 | yes/yes | 4 + 32 | 0 |

### Faults found by the bots

- **unfair** barrow delve (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** beast_nest delve (steady): steady could not clear it (gave_up, 5 deaths)
- **dull** catacomb hold (steady): 12 rooms entered again for 6 seen
- **unfair** crypt delve (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** cult_shrine delve (steady): steady could not clear it (gave_up, 5 deaths)
- **unfair** dragon_roost delve (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** flooded_depth delve (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** haunted_manor delve (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** ice_cavern delve (steady): steady could not clear it (gave_up, 2 deaths)
- **unfair** lava_depth delve (steady): steady could not clear it (gave_up, 2 deaths)
- **dull** mine hold (steady): 11 rooms entered again for 7 seen
- **unfair** vault_library delve (steady): steady could not clear it (gave_up, 3 deaths)
<!-- /bots:results -->

## Faults the first run found (its numbers are superseded), and what was done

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
