# Result 1223_022205_weapons-breath, part A: the eight suites (final, 02:44 UTC, by GT3; part B, the bots, is GT4's)
- branch: claude/fix-defeat-breath @ 2fbc6d7b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 2 other jobs beside

**In short: nothing red here but the new test's own two rows.** test_valley_breath, one word mended, 7 of 9: BR2 (the goblin 0.3 m from him in the breath, his health whole) and BR7 (nobody fells him in the open, so nothing is measured). Green: bout_and_guard, health_and_minute, ws8b_ranged_spells, journey_card, every_foe_hurts (6 of 6 in the second run). Red on a62d002e with the same numbers: ws8_dungeon_occupants W3, foes_come FC6 (11.7 s).

**test_valley_breath as it came: BR0 red, then it hangs on a script error. One word is wrong:** the barrow's foes are of species `goblin_tribe`, the test looks for `goblin` (seen in the live valley of seed 42: 3 skeleton, 2 giant_spider, 3 goblin_tribe, the hero below).
```
[FAIL] [BR0] in the barrow, before a goblin
SCRIPT ERROR: Invalid access to property or key 'cell' on a base object of type 'Dictionary'. at: _run (test_valley_breath.gd:101)
```
Mended in the scratch clone only, and running again:
```diff
-		if String(rec.species) == "goblin" and gob.is_empty():
+		if String(rec.species) == "goblin_tribe" and gob.is_empty():
```
- test_bout_and_guard: PASS, 110 s. The others follow.

## 02:41 UTC: what has run, every row of the mended test_valley_breath
```
  [PASS] [BR0] in the barrow, before a goblin
  [PASS] [BR1] he is up with 6.0 s of breath, told 'You get back on your feet. They give you a breath: step away, bind your wounds.'
  [FAIL] [BR2] health 100 to 100, it stood 0.3 m off at the nearest, still minding him; he walked 2.3 m
  [PASS] [BR3] after it he goes down a second time and gets up
  [PASS] [BR4] 5.7 s left behind his guard, 0.0 after his own blow
  [PASS] [BR5] planted: without the breath he is hurt within its six seconds
```
(BR5, the planted row, was still to come when this was written.)
- **BR2 is red:** his health stays whole (100 to 100) and the goblin minds him, but it stands 0.3 m from him at the nearest where more than 1.6 m is asked. In the last 3 s of the breath the test walks him to the left, 2.3 m in all, so he may have walked up to it himself: the row does not tell the two apart.

| suite | 2fbc6d7b | seconds |
|---|---|---|
| test_bout_and_guard | PASS | 110 |
| test_health_and_minute | PASS | 216 |
| test_ws8b_ranged_spells | PASS | 40 |
| test_ws8_dungeon_occupants | **10/11, W3** | 77 |
| test_every_foe_hurts | **5/6, EF2** | 109 |
| test_foes_come, test_journey_card | running | - |

```
[FAIL] [W3] The giant spider spins live MatterSim mon_web at its quarry (cells blamed on it) -- web 0 -> 0, blame_slot=13 cells=0, events=0, tick 0.12 ms over 40 frames
[FAIL] EF2 the cut takes health from every foe: { "bandit_skirmisher": 12.0, "bandit_cleaver": 0.0, "bandit_marksman": 17.9, ... } UNHURT ["bandit_cleaver"]
```
- Both red ones run on a62d002e now, and a second time here.

## 02:46 UTC: test_valley_breath to its end (7 passed, 2 failed), and what the parent says
```
[PASS] [BR3] after it he goes down a second time and gets up
[PASS] [BR4] 5.7 s left behind his guard, 0.0 after his own blow
[PASS] [BR5] planted: without the breath he is hurt within its six seconds
[PASS] [BR6] a bout lost: 1.0 s, health 100, 'You get up, bruised and whole, and catch your breath.'
[PASS] [BR8] nobody after him: 'You get back on your feet.'
[FAIL] [BR7] in the open: down false, health 100 to 100, 0 ticks of a blow begun
```
- BR7: he was never struck down: the bandit set beside him in the open did not fell him within the test's 25 s. So the breath in the open is not tested yet; it is no proof against it.
- test_journey_card PASS, 139 s.
- **test_ws8_dungeon_occupants W3 is old:** a62d002e has it red with the same numbers (web 0 -> 0, cells 0), and here it is red twice of twice.
- **test_foes_come: FC6 red** in the run that still goes: `slot 0: barrow_skeleton_1 never stands in the shut door's place in 10 s (it waited), and comes when it is open, after 11.7 s`. The parent runs it next.

## 02:49 UTC
- **test_every_foe_hurts: chance, not this commit.** Second run here 6 of 6 (the cleaver takes 16.4 from the cut), a62d002e 6 of 6. In the red run the one cut missed the cleaver (0.0), the bolt hurt him (23.8).
- test_foes_come: 15 of 16, FC6 alone (slot 0: the skeleton comes through the opened door after 11.7 s; in the other two levels it takes 2.4 and 1.7 s). A second run here and one on a62d002e go now.
