# Result 1230_idle_cures_gt10 (complete, by GT10)
- branch: claude/cloud-z-r29 @ 29fac0fe; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Nobody asked for this; any request goes before it.** Cures for two tests that GT10 found at fault, tried in scratch copies on cloud-z-r29 29fac0fece; no file of the game or of the repository is changed. The lines stand here for Z or the lanes to take.

1. `game/tests/pleas/test_pleas_play.gd` (and `_2`, which extends it): the first notice may be a chapter of a story. In `_play`, the line that picks the notice:
```
if String(ch["id"]).begins_with("accept:") and not String(ch["id"]).begins_with("accept:story:") and bool(ch["enabled"]) and qid == "":
```
2. `game/tests/playtest3/test_first_evening_keys.gd`, in `_killing()`, right after `_face(man.global_position)`:
```
		if bool(man.call(&"is_down")):          # in a brawl a cut is for one who lies there only when he looks down at him
			var mid := RigActor._middle_of(man as RigActor)
			pc.cam_yaw = atan2(pc.actor.global_position.x - mid.x, pc.actor.global_position.z - mid.z)
			pc.cam_pitch = atan2(mid.y - pc.actor.global_position.y - 1.6, Vector2(mid.x - pc.actor.global_position.x, mid.z - pc.actor.global_position.z).length())
```
**Running now; do not take them before the verdicts below are in.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_gt10_pleas | 29fac0fe | **FAIL** rc=4 | 174 | 4.7 | 0 |
| test_gt10_pleas_2 | 29fac0fe | **FAIL** rc=3 | 221 | 4.9 | 0 |
| test_gt10_evening (copy_1) | 29fac0fe | (green so; no row for seen.py) | 293 | 6.5 | 0 |
| test_gt10_evening (copy_2) | 29fac0fe | (green so; no row for seen.py) | 321 | 6.5 | 0 |
| test_gt10_evening (copy_3) | 29fac0fe | (green so; no row for seen.py) | 257 | 6.4 | 0 |
| test_gt10_evening (copy_4) | 29fac0fe | (green so; no row for seen.py) | 257 | 6.4 | 0 |
| test_gt10_evening (copy_5) | 29fac0fe | (green so; no row for seen.py) | 241 | 6.4 | 0 |
| test_gt10_evening (copy_6) | 29fac0fe | (green so; no row for seen.py) | 257 | 6.4 | 0 |
| test_gt10_pleas (copy_kind) | 29fac0fe | (green so; no row for seen.py) | 275 | 5.0 | 0 |
| test_gt10_pleas_2 (copy_kind) | 29fac0fe | (green so; no row for seen.py) | 329 | 5.1 | 0 |

**test_gt10_pleas** @ 29fac0fe (rc=4, 174 s)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 2, "stage": "it 0", "goal": "Klaaven, in Halafell: Klaaven has the cut nets.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser Aldric\'s Yard", "The Road In: Smoke over the Watchtower Crag", "The Road In: A Horse Called Bramble", "The Road In: The Barrow Mouth", "Klaaven: Nets in the grass", "Sigurd of Zanaedor asks for you (What You Left Behind)"], "compass_goal": false, "missing": "no pin says where \'Three nets in three nights\' goes on" }]]
FAIL PP3 F5 and F9 in the middle -- 
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
```

**test_gt10_pleas_2** @ 29fac0fe (rc=3, 221 s)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 4, "stage": "it 0", "goal": "Aulus, in Haliathas: Suetania says nothing; Aulus might.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser Aldric\'s Yard", "The Road In: Smoke over the Watchtower Crag", "The Road In: A Horse Called Bramble", "The Road In: The Barrow Mouth", "Aulus: The barred granary", "Dagna of Gwynorwick asks for you (What You Left Behind)"], "compass_goal": false, "missing": "no pin says where \'Who can open a barred door?\' goes on" }]]
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
```

test_gt10_pleas (copy_kind) @ 29fac0fe, lines asked for:
```
GT10 notices: ["accept:story:petition/true/", "accept:hamlet:hamlet_1/true/", "accept:q_500001/true/caravan_missing", "accept:errand_town_9_36196_cloth/true/", "accept:errand_town_9_36196_stone/true/", "laws/true/"]
```

test_gt10_pleas_2 (copy_kind) @ 29fac0fe, lines asked for:
```
GT10 notices: ["accept:story:petition/true/", "accept:hamlet:hamlet_3/true/", "accept:q_500001/true/caravan_missing", "accept:errand_town_25_36196_cloth/true/", "accept:errand_town_25_36196_timber/true/", "laws/true/"]
```
