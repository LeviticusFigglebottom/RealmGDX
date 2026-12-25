# State and queue at the pause of 25 December 2026

The project is paused on the owner's word. The next lead session starts from here and from the owner's local handoff folder. This page wins over older plans on what comes next. Letters: read this, then the last section of your INBOX.

Check every sha with `git ls-remote origin`.

## 1. The trees
| What | Branch | Sha |
|---|---|---|
| Trunk (country in the code, older than the builds) | `claude/one` | b7919ac0ae |
| Batch 9, the build the owner had until now | `claude/pc-country-b9` | 9a202aef1b |
| Batch 10, named by Z, QA's YES, old journeys unchanged | `claude/cloud-z-batch10` | 2671836802 |
| **The last merge: batch 10 and nineteen finished branches** | `claude/cloud-z-final` | 86ae59887d17f9c17901e4ab49d78837c8509591 |
| The same with its baked caches, from which the build is made | `claude/pc-country-b10` | the tip of the branch |
| Batch 11, begun by Z (batch 10 and Y's fronts, nothing run) | `claude/cloud-z-batch11` | 420744d3f6 |

`main` and `claude/one` have not been moved. **Next ship step for the trunk:** when the owner has played the build and it holds, fast-forward or merge `claude/pc-country-b10` into `claude/one`; `main` only at a ship gate.

**In the last merge, on top of batch 10:** the day of small places and the breach at the city's wall (FC); trade on the roads, city and seat told, "A Land at War" begins in his own realm's war (U); six worlds' own stories (PR); things worth wanting (DB); schools in the country's places (SK); sleet and thaw underfoot (WE); rooms that keep their floor (T); soles on the floor when he sits (motion); a find or deed for each of 69 kinds of wild place (Y); the settings page's footer (interface); three frame-time cures (perf); the arrow no longer leaps at a trunk's edge (weapons; never seen in the window); herds that stand along the slope and are heard (creatures; nobody has listened to it); he gets on and off the horse with his feet (motion 2a08af3e1, accepted by eye).

## 2. Batch 11: what goes in, in this order
New country number 4 (quarters), 3 (new mouths), home valley ground 4: **only new journeys move.**
1. Into `claude/cloud-z-batch11`: the head of `claude/pc-country-b10` (with its caches).
2. Y's fronts 89ad835a9 (in batch11 already), X's guild and credit `claude/cloud-x-guild` 8e0d610c34, DG and CT's forms `claude/cloud-dg-forms-ct` f22eade41e. U wrote at 20:42 UTC of a collector, a fair and a serjeant for batch 11: see STATUS_U.
3. The country map `claude/prod-ui-batch10` d4e02e4da6 when it is shown that the game closes with it (perf saw it close with the cure of 9a202aef1b; GT9's answer: `docs/cloud/gate`, name `map_close`).
4. Weapons' cloak on motion's getting on and off (which is in the last merge) (`claude/prod-weapons-ride` b985ed1588, its first run red in 4 rows, see the lane's notes), then people-walk: both change `voxel_rig.gd`, join by hand.
5. **The ground:** look's rock and teeth with worldgen's join (`claude/look-trial-kept3` 4071cf520c is the PATTERN, never merge it: old journeys and pass pages proved unchanged on that sha only, with worldgen's bad9e4fc6. Worldgen's branches have moved since: do not take `region_design.gd` and `region_plan_inputs.gd` whole, join by the numbered rules in the lane's notes and run test_country_kept and test_pass_pages_kept again; goldens of test_region_plan are to be written anew from the test's own numbers at the join; what moved and why: in the look lane's notes), slopes' ground 35d0f674f3 and rock 1211381793 (kernel ABI 15: new voxel libraries for Windows and Linux), the river 8f9047e5a7, the horse's rule (now `claude/prod-worldgen-horse` a89c6af576, never run). Look's skin 8d052da1f4 is WIP: on the karst hill it is better than before and still not good (fringe like brush strokes, straight outlines, flat until slopes' body stands on it): film look-skin and slopes-rock joined.
6. **The towns:** worldgen `claude/prod-worldgen-shapes-ten` 80d0595237 (hamlets of one quarter, the village as a parish), CT's table, FC's hours, X's trade, creatures' beasts, interface's quarters, people's walk.
7. Dungeons' mouths `claude/prod-mouths-ten`, nature's lands `claude/prod-nature-lands`.
8. ONE bake at the end; twenty journeys and sixty countries of numbers 0 AND 2 compared with the build of 25 December.

## 3. Towns: what is decided (the owner's order stands in `TOWNS_PLAN.md`)
- Census of 51 near places: 29 villages, 13 towns, 6 hamlets, 3 cities. So the VILLAGE matters most to a player.
- **Hamlet:** one quarter round its common thing, 4 to 9 buildings, one work. **Village = parish:** a core of 14 to 24 houses with a reasoned common, and one to three outlying hamlets of 4 to 8 houses, 80 to 250 m off, each its own record with `of` its village, the same settlement in the Chronicle, a share of its souls. Map and plate say "Draunbrook Mill"; law, standing, war and the ledger count it once.
- Kinds come from land and road; "no two alike" decides only between equals. Mills within 40 m of water or on a knoll. No lighthouse without a sea. A forge at crossroads and a charcoal kiln asked of CT.
- **Order of work:** hamlet at eye height, village, town, city. Each: plan on real ground, then eye height, then the next. Nobody dresses a village before the lead has accepted the hamlet's films. **Both hamlets were refused at eye height on 25 December;** cures are written, never run (the lane's notes).
- **The sheet of eight villages** (the lane's notes), judged by the lead on 25 December: the PRINCIPLE is accepted (one reads what each lives by; a core round its common, hamlets on their own ways). To mend before any dress: Ithenholt touches its Grange (at least 25 m of open land, test_parish asks it); no hamlet of the village's own trade (Rosenfell Mill, Yrorwick Pit); cottages stand in stiff double rows like barracks (Keluthas, Yrorwick, Rosenfell): turn and stagger them along their lane; grain villages have far too little field; ways bend at hard corners; Ulilmund strung out along its road. "No inn" of the audit: check role against building type. The owner has not seen this sheet.
- **A hamlet must follow its ground:** the farm's yard and strips lie at one height (9.63 m) where the land runs from 2 to 9.6 m, so its lower end stands 5 m above the tavern beside it. Cause: `MarketPlace._y` with `cx.smooth`; proposal in the lane's notes. First job of all.
- HB1's new measure (free = the horse rides in and goes back by the same steps) is NOT approved: look at the two ramp pictures first.
- Quarters on the map: pale washes and broken lines, names large and pale lying across them; boards at gates, square and a village's fork; a city shows districts far and quarters near. The sketch was sent to the owner; no answer.
- Names of clan quarters: the family of a household that lives there ("Thorne Row"), one table and one reader `QuarterNames.of()` / `.at()` (interface writes the reader, CT the words, MQ goes over them). DECIDED.
- Cities always have an academy, closed or hidden where the law forbids it.
- Bank: seeds 1 to 6 have none in the near country; it comes with market quarters.

## 4. Other decisions that hold
- **Rock** (the owner's complaint): bare rock only above about 45 degrees over more than 2 m; the body (ledges, blocks, fallen stones) is slopes', the skin look's.
- Mud and wet are felt 12 to 18 of 100 hours in meadow, 20 to 25 on the moor, 35 in the fen. Batch 12: length of day by season (summer 04:45 to 21:15, winter 08:00 to 16:15).
- "Things worth wanting": W per place, one matter in three pays with a thing (MQ), each lord leaves one thing of his own (DB). The weight of goods was not built.
- The rider's cloak hangs open over the croup, lifts at the gallop, comes late when he swings.
- Audits: `docs/cloud/qa/AUDIT_11.md`. Its rows are handed out (N 1 to 5, MQ 1, U 6 and 7, DB 8). Cheapest with most effect: no tax and grain price in one breath after a story's gravest sentence.

## 5. Known faults a player can meet
- Squares and towns are still laid the old way; stepped heaps of ground under hut, waterhole and windmill; the waterfall's lip and cliff in the valley are the old ones.
- On seed 2 he is held for up to 2.8 s on level ground before one cave mouth.
- A quick save, the turn of the day and some minutes on the road stop the game for a moment (life systems: about 14 ms of a frame in the valley).
- First meeting with a mammoth: some seconds, once per session.
- The game hung on Linux at closing while map sheets were waiting; on Windows closing is clean in every check of 25 December, but nobody has tried it while the map is being drawn.

## 6. Queue after batch 11
1. A quiet ride to the far city and one hour of play, with numbers; all 88 kinds of place judged by eye, twelve to a sheet.
2. Performance: life systems part by part, the cold country's first minute, unowned objects (1,414 per world).
3. Batch 12: day by season, thaw's sounds, great water.
4. Trunk, then `main` at a ship gate; the owner decides on publishing.
5. The plan to the full game: `docs/cloud/SLICE_PLAN.md`; what each system still lacks: the owner's local handoff and `docs/cloud/SPEC_LEDGER.md`.
