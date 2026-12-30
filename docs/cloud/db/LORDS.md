# The lords: read and beaten, and what each leaves (WIP, 25 December 2026)

The lead's order of 25 December, 15:11 ET. Stopped half way by "finish and pause"; what is here was measured on batch 10's named head
2671836802 joined with `cloud-db-worth` 003cf15de. **No number of any lord has been changed yet.**

## How it is measured
`tools/run_db_lords.gd` has every lord fight the same hero, fit for the place's tier, in his own room with his escort, each time in a place of its
own: three halls by **the plain reader** (`bots.json` `duels.styles.plain_reader`: has never heard of him, reads four tells in five, guards what a guard
holds, steps aside from the rest, strikes when he stands open), one by **the stranger**, who only swings. Off the fight itself it writes how long
each stroke stood on the body before it landed (a false one: since it turned) and how long he stood open after it. Wanted: the reader wins two of three, the stranger loses, no sign under 0.4 s.

    godot --headless --path game --fixed-fps 60 --script res://world/dungeons/db/tools/run_db_lords.gd -- --only=<id>,<id> --tiers=1,2,3 --out=<file>

One game holds 3.4 GB: two at a time. A lord takes three to five minutes for the three tiers.

**Older duel tables are too kind.** A second fight between the same two had the same site id, and the save remembers how far a fight had come: it
began in the lord's later phase with less health, or met nobody. The rematches of `test_db_boss_duels` ("again, in two other halls") had this
fault. Mended: every duel has a place of its own. **The whole duel test has not been run since.**

## Before (2 of 28 lords whole, a third in part; nothing else was finished)
| lord | tier | the reader wins | health left | seconds | who only swings wins | shortest sign |
|---|---|---|---|---|---|---|
| blight_source | 1 | 3 of 3 | 63 % | 56 | 0 of 1 | 0.80 s |
| blight_source | 2 | 3 of 3 | 43 % | 46 | 0 of 1 | 0.80 s |
| bone_lich | 1 | 3 of 3 | 53 % | 26 | 0 of 1 | 0.80 s |
| bone_lich | 2 | 3 of 3 | 85 % | 34 | 0 of 1 | 0.80 s |
| bone_lich | 3 | 3 of 3 | 64 % | 29 | 0 of 1 | 0.80 s |

- **One warning, the bandit captain at tier 2** (halls 0 and 1): the reader wins 2 of 2 (72 % left, 33 s), but **who only swings won 1 of 2**, and his shortest sign is 0.50 s, the shortest measured. He is the first to change, and by the order's rule by his timing and opening before his heart and blow.
- The rules allow no wind-up under 0.45 s (`rules.tell_s`) and no turn of a false stroke under 0.6 s. Whether the body SHOWS it that early nobody has looked at.
- The pillar troll stood open 1.3 s after every blow, whatever became of it (guarded, dodged, struck). The opening is his body's `recover_s` (0.8 to 1.3 s by kind, `data/combat/encounter_tuning.json`), a parry's `reel_s` x 2.2 (0.9 to 1.4 s before that).
- That tier 3 lords beat the hero who only just fits (19 falls in 28 delves, BOTS.md) was measured in whole delves, with what was left of his health and draughts, by one who reads seven of ten. Duels from full health do not show it. To be parted: the lord, or the way to him.

## What each leaves
Each of the 28 lords (and the Vault's Warden) leaves one thing of his own, `loot.json` `trophies`. New: it is seen on him while he fights and lies by him after
(`DbLordThing`, forms in `lord_things.json`); a teller of rumours says how he wears it; the nearest village speaks of it once while he has it with him; in the pack it does something:

| What | Things |
|---|---|
| opens one lock a place (`tool: key_ring`) | founder's key, gaoler's ring |
| lifts a bar from the wrong side (`tool: grapnel`) | troll's tusk |
| tells the hidden way of a level (`tool: lantern`) | lich's page, smuggler queen's ledger, sapper's map, drake's crystal |
| some dwellers notice him later (`quiet`) | oath-ring, buckle, rat's knot, den claw, serpent's fang, warden's shard, dragon's horn, hive's wing, locket, thorn crown, rite-knife, physician's bag |
| a meal feeds more (`feeds`) | war-ladle, hag's spoon |
| spares him a harm of the room or a gaze (`spares`, new) | fire: ember-gland, frozen heart; water: still heart; stones: chain-link, vault crest; gaze: oracle's eye, basilisk's lid; the dark: sun mask |

A lord's own blows are never lessened. **Not agreed with W yet; not seen by anybody, not even on llvmpipe:** where it hangs on each body is reckoned from his height and girth, and it does not follow a limb. The creatures' own `trophy.piece` wins where a body has one.

## The first dungeon near him (seeds 1 to 4; 5 to 8 were not run)
`tools/run_db_first.gd`: metres by road from the home's square. The home's own barrow stands in every world and comes before all of these. `--play=1` has the looker play each; not run.

| seed | first | second | third |
|---|---|---|---|
| 1 | spire, hold, tier 2, 557 m | sunken temple, delve, tier 3, 924 m | cult shrine, hold, tier 2, 988 m |
| 2 | beast nest, hold, tier 2, 436 m | haunted manor, hold, tier 1, 769 m | crypt, den, tier 1, 841 m |
| 3 | fey hollow, den, tier 1, 800 m | beast nest, delve, tier 3, 933 m | barrow, hold, tier 2, 999 m |
| 4 | **sunken temple, deep delve, tier 5**, 715 m | sunken temple, delve, tier 3, 826 m | crypt, hold, tier 2, 995 m |

No two of the four begin with the same kind. **Seed 4 begins with the hardest thing of the country, and its second is the same kind again**: for worldgen, the nearest mouth to the home should be of tier 1 or 2. That moves places: only with a new country number.
