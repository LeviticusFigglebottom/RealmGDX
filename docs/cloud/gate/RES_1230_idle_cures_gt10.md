# Result 1230_idle_cures_gt10 (part, 8 to come, by GT10)
- branch: claude/cloud-z-r29 @ 29fac0fe; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 0 red at the first run, 8 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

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


