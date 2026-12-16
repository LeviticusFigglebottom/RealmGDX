# prod-quest <-> prod-mount hooks (the orientation's "earn or buy a horse" and "ride to the barrow mouth")

Lane prod-quest (branch `claude/cloud-prod-quest`) owns the orientation questline. Lane prod-mount (branch
`claude/cloud-prod-mount`) owns the horse, riding, Harrow's Stable and its stablemaster. prod-mount published its side
first (`docs/slice/prod-mount/QUEST_HOOKS.md`, commit `94df7f7`); **this lane adopts it as written**. Where the two
files disagree, prod-mount's file describes what the mount code does and this file describes what the quest calls.

## What the quest reads and calls

The quest finds the mount node at run time, so it works before and after prod-mount merges:

```gdscript
# game/scenes/valley/valley_orientation.gd  ValleyOrientation._mounts()
if ResourceLoader.exists("res://scenes/valley/valley_mounts.gd"):
    mounts = load("res://scenes/valley/valley_mounts.gd").of(valley)     # prod-mount's ValleyMounts
else:
    mounts = OrientationMountStub.of(valley)                              # this lane's stand-in (below)
```

| prod-mount API (QUEST_HOOKS.md) | used by the quest for |
|---|---|
| signal `mount_acquired(slot, horse_id, how)` | step 7 "Harrow's Stable" completes (`how` = `bought` or `earned`) |
| signal `quest_offer_taken(slot, horse_id)` | the player asked to earn her: the quest calls `grant_horse(slot, horse_id, "earned")` at once (the crag is already clear: step 6 came first) |
| signal `mounted(slot, horse_id)` | step 8 "The Barrow Mouth": riding is checked with `is_mounted` on arrival; the signal only wakes the check |
| `owns_horse(slot)` | step 7 on entry (a horse bought before the step was reached completes it at once) and the skip |
| `is_mounted(slot)` | step 8 arrival test |
| `grant_horse(slot, "bramble", "earned")` | earn path; and the **skip** (idempotent: `already_owned` is fine) |
| `stable_anchor() -> Vector3` | the step-7 map pin and journal waypoint |
| `set_quest_offer(slot, enabled, text)` | on while step 7 is active, with the text "Ask Maud how a stranger might earn her"; off when the step ends or the line is skipped |
| `horse_state(slot)` | the card's line ("Bramble waits in her stall" / "Bramble is under you") |

Names come from prod-mount's data: the horse **Bramble** (a bay mare with a white blaze), **Harrow's Stable**
(anchor id `belorgard_stable`), the stablemaster **Maud Harrow** (resident key `maud_harrow`), 150 cp. The quest's
own text uses these names (`game/quests/data/orientation.json`), and reads `horse_state(slot).name` when present.

"The barrow mouth" is `ValleyWorld.barrow_pos` (the landmark `sunken_barrow`, the Sunken Barrow stone archway at
(-14, 136)). Step 8 completes when the player is within 12 m of it **and** `is_mounted(slot)` is true, or when the
player enters the Hollowbone Barrow by its portal (`LivingValley._in_dungeon`), mounted or not (prod-mount's rule is
"dismount to fight").

## What the quest offers prod-mount

| Call on `ValleyOrientation.of(valley)` | returns |
|---|---|
| `current_step_id(slot) -> String` | `"stable"` while the stable step is active (prod-mount may word Maud's card by it) |
| `stable_terms(slot) -> Dictionary` | `{earned: bool, reason: String}`: `earned` is true once this slot cleared the Watchtower Crag (step 6), with Maud's reason line ("The crag-rats had two of my colts off the south paddock. You put them in the dirt.") |
| signal `step_started(slot, step_id)` / `step_completed(slot, step_id)` / `line_finished(slot, how)` | for any lane that wants to react |

## The stand-in until prod-mount lands (`OrientationMountStub`)

`game/quests/orientation/orientation_mount_stub.gd`, one node under LivingValley named `OrientationMountStub`,
created only when `res://scenes/valley/valley_mounts.gd` does not exist. Same signals and calls as above, so the
quest code has one path. It has no horse model and no riding: the interact key within 3 m of its stand-in anchor
(world (44, 10), the paddock behind Ser Aldric's yard) opens the shared interaction card "Harrow's Stable" with
"Buy Bramble (150 cp)" (through the one purse), the quest's earn choice, and "Saddle Bramble" once owned (sets the
stub's mounted flag, emits `mounted`). It saves nothing: when prod-mount merges, its TRVL `valley_mounts` subsystem
is the horse's save and the stub file can be deleted (nothing else references it).

**Merge point:** when `claude/cloud-prod-mount` merges, delete `orientation_mount_stub.gd` (+ `.uid`); no other edit
is needed. The orientation test `test_orientation_line_live.gd` then runs against the real stable (its gate on the
stable uses only the API above).
