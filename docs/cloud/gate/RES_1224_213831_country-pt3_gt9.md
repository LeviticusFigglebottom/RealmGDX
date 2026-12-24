# Result 1224_213831_country-pt3_gt9 (complete, by GT9)
- branch: claude/pc-country-pt3 @ bff5aa4f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 5 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 8

**Taken by GT9, 21:40 UTC: test_shot_as_drawn, test_compass_goal, test_enlist_journey, test_war_is_named.** (test_projectile_aim, test_cloak_falls, test_throwing, test_hand_grip are GT10's.) What is not named here is free.

**test_shot_as_drawn, AS1 "standing, as low as the lens goes", goes red by chance: 2 of 3 runs, and not only with the country.** Red here at 6.4 degrees at the most during the draw, red on 8e62a8a1, the playtest tree merged in, at 6.5 (row "base"), and green on a second run here (row "again"). It was 0.0 at the loose in both red runs. So it is no verdict against the merge; the weapons lane should see what moves in the draw at that angle.

**test_compass_goal, one row red, CG11, and it is the country's:** the test wipes his map, then uncovers 20 m about Belorgard's smithy, and wants the forge's sign on the compass; the list stays empty. Green on 8e62a8a1, the playtest (row "base"); red with the same row on f78f5492, the country (row "base2"). On prod-ui-country-map 1a506f24 GT8 has CG11 red as well, there with a "wild" place in the list.

**test_enlist_journey: no verdict from the first run, cut by my clock at 1502 s** with 86 rows green and none red; it had just begun its last part, WALK (the walk by keys in a New Journey). It runs again with 70 minutes (row "long_clock").

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_shot_as_drawn | bff5aa4f | **FAIL** rc=1 | 382 | 4.1 | 0 |
| test_compass_goal | bff5aa4f | **FAIL** rc=1 | 179 | 4.1 | 0 |
| test_enlist_journey | bff5aa4f | **CUT at 1502 s** | 1502 | 4.4 | 0 |
| test_war_is_named | bff5aa4f | pass | 259 | 3.9 | 0 |
| test_shot_as_drawn (base) | 8e62a8a1 | **FAIL** rc=1 | 309 | 3.6 | 0 |
| test_shot_as_drawn (again) | bff5aa4f | pass | 307 | 4.2 | 0 |
| test_compass_goal (base) | 8e62a8a1 | pass | 86 | 3.4 | 0 |
| test_compass_goal (base2) | f78f5492 | **FAIL** rc=1 | 157 | 4.0 | 0 |
| test_enlist_journey (long_clock) | bff5aa4f | pass | 1678 | 4.5 | 0 |

**test_shot_as_drawn** @ bff5aa4f (rc=1, 382 s)
```
  [FAIL] AS1 standing, as low as the lens goes: the arrow is at most 6.4 degrees off its way in 61 ticks of the draw (10 after a leap of the mark let off), 0.0 at the loose
```

**test_compass_goal** @ bff5aa4f (rc=1, 179 s)
```
CHECK FAIL CG11: no sign of a place he has not found; the forge once he has []
TEST compass_goal FAIL (36 checks, 1 failed)
```

**test_enlist_journey** @ bff5aa4f (rc=-9, 1502 s)
```
... last lines:
PASS [STANDS] asked how the war stands, the serjeant says it from below: the realm is at peace, and what a man on the roll has to do  (How the war stands / the Empire of Caelenwyn / Leave /  / The Empire of Caelenwyn is at peace.
What is open to you:
- You serve in this host. Answer the roll at the serjeant's post, and be at hand when the drum beats. / Our host / not called out /  /  / So it stands / )
PASS [REIGN] a crown that has passed from him is told on a card, with what is left to him  (The crown is gone / The end of a reign / Leave /  / The crown of the Empire of Caelenwyn has passed from you. The Holy See of Morenfell is no more (taken by the Empire of Caelenwyn). You keep your life, your house and your name. /  /  / Go on without a crown / )
PASS [REIGN] and told once
PASS [DISCHARGE] at the term's end he is told, once  ([{ "t": 52132740, "slot": 0, "kind": "term_over", "text": "Your time in the host of the Empire of Caelenwyn is served. The serjeant has your discharge and what is owed you." }])
PASS [DISCHARGE] the card offers the discharge with both sums, and no more to walk out from  (The Recruiting Serjeant / Serjeant Linnet Thatch, for the Empire of Caelenwyn / Leave /  / "Footman in the host of the Empire of Caelenwyn, until day 36203," Serjeant Linnet Thatch reads from the roll. No war now: you hold the town and answer the roll. You will be called if war comes. / Your rank / Footman / The wage / 10 copper a day / Pay due / 10 copper / Next roll / by day 36205 (today is day 36203) / In the line / battles 0, marks 0; file-leader at 4 marks and 1 battles /  /  / Take your di)
PASS [DISCHARGE] discharged with honour: paid, thought well of, on nobody's roll, free to sign again  (purse 256 -> 280, regard 0 -> 60)
PASS [PEACE] no drum beat in a land at peace
-- WALK
  the world: old_empire, seed 1 (a newcomer)
[u_enlist_walk] BOOT {"begin_button":true,"boot_ms":82028,"experience_button":true,"experience_id":"sandbox","journey":"{ \"id\": \"sandbox\", \"road\": \"sandbox\" }","new_game_button":true,"ok":true,"person":72057594037928279,"pitch":"The Open World. Press it again to decide when you arrive.","preset":"old_empire","purse":225,"seed_typed":1,"start":"d36196 15:00 (+0h00)","status":"The Old Empire · Seed 1","ways":["","","","",""],"who":"Jory of Quenothas (-)"}
```

**test_shot_as_drawn (base)** @ 8e62a8a1 (rc=1, 309 s)
```
  [FAIL] AS1 standing, as low as the lens goes: the arrow is at most 6.5 degrees off its way in 61 ticks of the draw (9 after a leap of the mark let off), 0.0 at the loose
```

**test_compass_goal (base2)** @ f78f5492 (rc=1, 157 s)
```
CHECK FAIL CG11: no sign of a place he has not found; the forge once he has []
TEST compass_goal FAIL (36 checks, 1 failed)
```
