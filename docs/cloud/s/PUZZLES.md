# Dungeon puzzles (cloud S, sub-lane puzzles)

Every site dungeon plan (docs/slice/site-dungeons/PLAN_FORMAT.md) gets a handful of puzzles: generated from the plan,
always solvable (a solver proves it), graded 1..5, skippable at a price, and never in the way of the main quest
without another way through. Simple by default (tier 1 gets one small puzzle), deeper on request (tier 6 gets up to
six, and the theme's `grade_by_tier` or the core `complexity_by_tier` raise their size).

## Files

| file | what |
|---|---|
| `game/world/dungeons/puzzles/site_puzzles.gd` | `SitePuzzles`: `generate(plan)`, `build(...)` (one puzzle), `act(pz, action)`, `skip(pz, method, items)`, `line` / `clue_line` / `text_keys` (text) |
| `game/world/dungeons/puzzles/site_puzzle_models.gd` | `SitePuzzleModels`: the 13 state machines (`moves`, `step`, `goal`) |
| `game/world/dungeons/puzzles/puzzle_solver.gd` | `SitePuzzleSolver`: `solve` (BFS, shortest logic solution), `prove` (one puzzle), `check(plan, doc)` (every gate), `before_rooms(plan, room)` |
| `data/dungeons/puzzle_rules.json` | core: counts and complexity by tier, grade bands, room roles and spine share, model verbs, alternative numbers (force hits, skill dc), skip price keys and scaling. No theme nouns. |
| `data/themes/fantasy/dungeons/puzzles.json` | theme: the 13 families (model, grade_mul, info_bonus, clue placement, alternatives, skip methods with prices, hooks), per-kind family weights, magic tag -> spell ids, fallback names, words, and every text line |
| `game/world/dungeons/tests/test_site_puzzles.gd` | headless gate, registered in `tools/ci/run_godot_headless_ci.ps1` (`test_site_puzzles`) |

## Generate

`SitePuzzles.generate(plan) -> {format "realm-site-puzzles", version 1, site_id, plan_digest, puzzles [Puzzle]}`.
Pure data; reads the plan and never writes it, so the plan's digest holds (the test checks byte-equal canonical JSON
before and after). Randomness: `SiteRng(plan.seed, 0x9A22)` with a fork per puzzle; nothing else.

- **Rooms.** Candidates are the plan rooms whose role is in `rooms.roles` (room, set_piece, lever, key, reward,
  secret), never the entrance or the boss room. The count is drawn from `count_by_tier`. A room is **main** when it
  is on the spine or holds the key or lever of a lock on the spine; main rooms weigh `spine_weight` (0.25) against
  1.0 off it and take at most `spine_max_share` of the puzzles.
- **Family.** Drawn by the room's level kind from `kind_weights` (a breach level uses its own kind's weights),
  each family's weight divided by `1 + 2 x uses` so a dungeon mixes families.
- **Complexity** c 1..5 from the theme's `grade_by_tier` (core `complexity_by_tier` when the theme has none) sizes
  the model (more pools, mirrors, bells, rings...). The **grade** comes after, from what the solver finds.
- **Opens.** The room's reward, the key or lever of its lock, else a cache.

### Revision 2 (cloud DB, 2026-12-23)

`SitePuzzles.REV` 2, for every generated place but a den. What moved and why: INBOX_DB "content, not length" (136 of 600
holds had no riddle, since `spine_cap` is 0 for one riddle and all free rooms lay on the main way; 404 of 600 delves had
theirs from one or two families; and a clue in another room was drawn but never stood in the world).

- **How many**: `count_by_tier`, and never under `least` (hold 1, delve 3, deep delve 4). A level without a riddle comes
  first. Side rooms first; one on the main way at most, more only to reach `least`. Never behind a hidden door.
- **Each another family** in a place; when the level's kind has none left, one of the place's kind (`kind_more` adds to
  kinds that had three to five), then any.
- **Told elsewhere**: half of them, at least one (`far.share`), take a family that cannot be read off the thing itself
  (`far` in the theme: pools, scales, mirrors, bells, bones, seal, lock), and all its clues lie in one other room that is
  reached before it (`before_rooms`: not behind its lock, not hidden), sooner one that holds nothing else. The others
  have their clue where they stand.
- **In the world**: `SiteLive.points` has a point `clue:riddle:<riddle>:<room>` wherever a clue lies in another room (all
  places, hand-laid ones too). Looking at the riddle names the room to look in until it has been read, then says it
  again. The key of the great lock is only had where it hangs.
- **It holds what it lies over**: a chest, key or lever with a riddle over it says "the mechanism in this room holds it"
  until the riddle is worked, forced or skipped (`SiteLive.guard_of`). Solving frees the chest; the player opens it.
- **By the interact key alone** (`SiteLive.next_press`): the first press looks. Then, for one who has been told how (or
  needs no telling), each press is one move of the shortest way; for one who has not, a strike where it can be forced,
  else the same words again. Free play with the verbs still needs the puzzle panel (PC UI lane).
- **Which plans**: the plan says so itself. The planner writes `rev` (`SitePuzzles.REV`) before the digest; a plan with
  `mission.own` counts as new too. A plan with neither is from before: old counts, old families, old clue rooms, and no
  chest is held. A place somebody has entered keeps its plan (the save holds it), so its riddles stay. Frozen plans of
  then and the riddles they had: `tests/fixtures/old_form_plans.json`, test S11.

### Puzzle record

```
{id, family, model, room, level, complexity, main, spine, grade 1..5, length (shortest logic solution, -1 none),
 params {model layout}, state {v [int], solved, via, force, skipped}, start [int] (v at the start),
 goal {...} (what solved means, for the live game and the doc), actions [verbs],
 solutions [{via: logic|knowledge|force|skill|magic, cost {...}, steps [actions]}],
 alts {force {hits, noise_per_hit}, skill {skill, dc, fail_noise}, magic {tags}},
 skip {method, price, effect, methods {id: {price {noise|time|damage|reward_loss|item}, effect}}},
 clues [{key, args, room, level}], opens {kind, ...}, text {name, intro, solved, args}}
```

`solutions[].steps` are player commands: replaying them through `act` from the start solves the puzzle (the
solver does exactly that).

## Player API

- `SitePuzzles.act(pz, action) -> {ok, puzzle, state, solved, events}`. `action` is a string (`"pour:0:1"`,
  `"light:3"`, `"press"`, ...) or `{verb, arg}`. Universal verbs: `reset` (back to the start: no puzzle can
  softlock), `force` (one hit; `alts.force.hits` hits open it, each a `noise` event), `skill:<total>` (the caller
  rolls d20 + skill the way `DungeonMechanics.attempt_lockpick` does; total >= `alts.skill.dc` opens it, else a
  `skill_fail` with noise), `cast:<tag>` (a spell whose magic tag is in `alts.magic.tags`). Illegal commands return
  `ok false` and change nothing. Events: `water`, `light`, `tilt`, `beam`, `grind`, `tone`, `discord`, `moved`,
  `wrong` (damage), `item`, `plate`, `trap` (damage, noise), `lever`, `needle` (count right), `scrape`, `noise`,
  `strain`, `skill_fail`, `no_effect`, `solved {via}`.
- `SitePuzzles.skip(pz, method = "", items = []) -> {ok, puzzle, state, solved, events, price, effect}`: charges
  the method's price (noise, damage, time, a share of the reward, or an item that must be in `items`) and opens.

## Families and their state models

`v` is the whole logic state (one flat int array, so the BFS key is cheap). Sizes are for c = 1..5.

| family (theme) | model | layout | v | moves | goal | sizes |
|---|---|---|---|---|---|---|
| sluice_pools (water level) | pools | caps, inlet on pool 0, outlet on the last, sluices both ways between neighbours | levels | `fill:i`, `drain:i`, `pour:i:j` (until i empty or j full) | pool g at level L (the mark) | 2-4 pools, caps 3..4+c; the (g, L) picked from the BFS of all reachable states at the distance nearest 1 + 2c |
| brazier_ring (fire and light) | flip_ring | n braziers on a ring, each linked to its neighbours | lit bits | `light:i` flips i and both neighbours | all lit | n = 3 + c; start = all lit with c + 1 distinct presses applied (so solvable) |
| counterweight_scales (weights) | balance | masses | 0 shelf / 1 left / 2 right per weight | `put:i:l`, `put:i:r`, `take:i` | left - right = target | 3-6 weights, masses 1..3+2c; target the difference whose fewest weights is nearest c + 1 (enumerated) |
| mirror_beam (mirrors) | beam | w x h grid, light from the west on `src_row`, mirrors, pillars, receiver [side, index] | orientation per mirror (/ or \) | `turn:i` | the beam leaves the grid at the receiver | 4-6 x 3-5, 2-6 mirrors, 0-2 pillars; receiver = exit of a random setting; start = the setting farthest (in flips) from every solving one |
| bell_chime (sound) | tones | pitch per bell, melody | progress | `strike:i` (right pitch advances, wrong resets; a `tone` event tells the pitch) | melody done | 3-6 bells; c <= 2 low to high, else a melody of n + c - 2 notes given by the clue |
| ancestor_bones (bones and names) | lineage | k names from the family line (founder first) | person in each niche | `swap:i:j` | every niche holds its own | k = 2 + c (max 6); names from the builder culture's name rules (`HamletPeople.generate`), clues "X, child of Y" spread over earlier rooms |
| history_seal (site history) | seal | facets, options, answers | dial per facet + opened | `turn:q`, `press` (wrong = damage) | opened | 1-3 facets from the plan: builder culture, age band (< 100, < 300, < 600, older years), breach cause, faction now; options are real alternatives (other cultures, causes, factions of the kind) |
| many_way_lock (multi-solution) | lock | key_room | has key, open | `take_key` (in the key room), `use_key` | open | force, pick (skill lockpicking), magic (stone, heat, rot) and the key: four honest ways |
| pressure_plates | plates | plate cells (a random self-avoiding walk), start | position, pressed mask | `step:k` to a neighbour; a pressed plate fires the darts and resets | every plate pressed once | 4-10 plates (a Hamiltonian path exists by construction) |
| star_dials (rotating rings) | rings | positions, coupling (a ring may drag the next) | position per ring | `turn:i` | all marks up | 2-4 rings of 4 or 6; start = random turns from solved |
| lever_bank (levers with feedback) | levers | target | bits + open | `pull:i`, `try` (needle event counts the right levers) | open | 3-6 levers |
| water_channels (flow) | pipes | grid of channel blocks (n e s w bits), the turnable ones, inflow row, wheel row | quarter turns per turnable block | `rotate:i` | water flows unbroken from the inflow to the wheel | 2x2 to 4x3, up to 6 turnable (path + decoys) |
| statue_push | push | grid, walls, plate | player cell, statue cell | `move:n/e/s/w` (pushes the statue) | statue on the plate | 4-6 square, c + 1 walls; generated then BFS-picked nearest 3 + 2c moves |

Every family's `reset` makes dead ends impossible; the solver needs no reset (its paths never use it).

## Ways through

- **logic / knowledge**: the model's moves. Families whose answer lives in the site's story (`ancestor_bones`,
  `history_seal`, `bell_chime`) are labelled `knowledge`.
- **force**: `force_hits_base + force_hits_per_grade x grade` hits, `force_noise_per_hit` each.
- **skill**: dc = `dc_base + dc_per_grade x grade` (8 + 3g: 11 .. 23) on the family's skill (lockpicking,
  athletics, strength, music, history, lore, mechanics).
- **magic**: a core tag (heat, cold, water, stone, air, charge, rot, holy, mind); the theme maps it to spell ids
  of `data/themes/fantasy/magic/spells.json` (`magic_tags`), listed in the solution's cost.
- A **main** puzzle always has at least one of force, skill or magic; a family without any gets force.

## Grading

`score = shortest logic length x grade_mul + info_bonus` (theme, per family: the info bonus prices hidden
information such as the needle of the levers or the lineage to be read off walls); `grade = 1 + thresholds reached`
with `grade_bands.thresholds` [3.5, 6, 9, 12]. A lock without a reachable key grades on length 1. 6 seeds x 13
kinds x 6 tiers: grades 1: 311, 2: 326, 3: 440, 4: 117, 5: 33.

## Skip

Each family has one or more skip methods with a price in noise, time, damage, reward_loss (share of the room's
reward lost) or an item; numeric prices scale by `1 + 0.25 x (grade - 1)`, reward loss caps at 0.9. The default
method is the first that needs no item; when none does, a `force_through` (noise and damage) is added. Effects:
`opens`, `opens_reward_lost`, `opens_alarm` (text `puzzle.skip.<effect>`).

## Clues and honesty

`before_rooms(plan, room)` walks the plan like `SiteDungeonLint.solve`: the same passable edges, one-way doors from
their `from` side, links, locks opened once their key room is reached; plus the puzzle's room shut (no edge or link
through it), every lock whose key or lever lies in it held back, and hidden (secret) passages not taken. A
`before` family puts each clue in a random room of that set (the puzzle's own room when the set is empty); a
`local` family's clue is in its own room. The lock's key goes in a `before` room (none: no key way, the other three
remain).

`SitePuzzleSolver.check(plan, doc)` violations: `NO_ROOM`, `TWO_IN_ROOM`, `BAD_ROOM` (entrance or boss),
`SPINE_NOT_MAIN`, `SOLUTION_FAILS:<via>` (a declared way does not open it when replayed through `act`),
`UNSOLVABLE` (no way at all), `LOGIC_UNSOLVABLE`, `NOT_SHORTEST` (the declared logic way is not the BFS length),
`NO_SKIP` (no priced item-free skip that opens from the start and from part-way), `SPINE_NO_ALT`, `BAD_GRADE`,
`CLUE_BEHIND_PUZZLE:<room>`, `KEY_BEHIND_PUZZLE:<room>`.

## Hooks into game systems

| system | how the puzzles use it | live? |
|---|---|---|
| `SiteDungeonPlanner` plan: rooms, roles, spine, locks, key rooms, links, rewards | rooms, main-way flag, opens, `before_rooms` | yes (data) |
| `SiteDungeonLint.PASSABLE` and its walk | reachability of clues and keys | yes |
| plan `era_layers` (builder culture, years_ago, breach cause), plan `faction` | the history seal's questions and clues | yes (data) |
| `SiteDungeonStory._culture_word`, `years_phrase`, `text().factions` | clue lines in the story's own words | yes |
| `HamletPeople.generate` (culture name rules) | the names of the lineage | yes |
| `DungeonMechanics.attempt_lockpick` (dc 10 + 4 x tier, d20 + lockpicking, noise 15/25/45), `pickup_key`, `use_lever` / `toggle_switch` | the skill roll the caller makes for `skill:<total>`; `take_key` / `use_key`; lever verbs | API shape matched; not wired |
| mission mechanics `water_level`, `ambience.fluid`, room feature `flood_line` | the water families' weights per kind (sewer, flooded depth) | weights only |
| magic spells (`data/themes/fantasy/magic/spells.json`) | `cast:<tag>` and the spell ids in the cost | data only |
| occupant awareness / noise (`noise_emitted`) | `noise` events and skip prices | events only |
| SiteDungeonLights, MatterSim heat and water | named in the families' `hooks`; not driven yet | no |

## Live vs not

Live (tested headless): generation for every kind and tier, the 13 models, the solver and `check`, `act`, `skip`,
text resolution. Not yet: placing puzzle props in rooms (the furnish layer's `clue_spots` are the natural anchor),
wiring `act` to `DungeonMechanics` command ops and the save (`DUNG` chunk), driving MatterSim water/heat and lights
from puzzle events, and showing clue lines in the HUD. `generate` is not called by the planner, so plan digests and
plan sheets are unchanged.

## Gate

`test_site_puzzles.gd` (default 6 seeds; `-- --seeds N`): 468 plans, 1227 puzzles, all proved; each solver path
replayed through `act`; all 13 families appear; grades 1..5 all occur; same plan -> same puzzles; plan untouched;
every text key in the theme; every clue line resolved; logic, knowledge, force, skill and magic ways all occur;
the player API (illegal command, failed and passed skill rolls, right and wrong spell, item skip, reset); planted
faults F1 unsolvable mirror grid, F2 clue behind its own puzzle, F3 main-way puzzle without another way, F4 no
item-free skip, each rejected; about 24 s.
