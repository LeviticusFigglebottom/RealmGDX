# prod-mount <-> prod-quest hooks ("earn or buy a horse")

Lane prod-mount (branch `claude/cloud-prod-mount`) owns the horse, the Belorgard stable and its stablemaster. Lane
prod-quest (branch `claude/cloud-prod-quest`) owns the orientation questline step "earn or buy a horse" and the step
after it ("ride to the barrow mouth"). This file is the contract. prod-quest's side is
`docs/slice/prod-quest/MOUNT_HOOKS.md` on its branch; if the two disagree, this file describes what the code does.

## Where to find it

```gdscript
var mounts := ValleyMounts.of(valley)      # one node under LivingValley (game/scenes/valley/valley_mounts.gd)
```
`ValleyMounts.of()` creates it on first use; the valley builds it after the world is ready
(`ValleyEconomyBinding.after_world_ready`). Everything is per `player_slot` (no singletons).

## Names (data: `data/ai/mounts.json`)

| Thing | id | Player-facing name |
|---|---|---|
| The horse | `bramble` | **Bramble**, a bay mare with a white blaze and black points |
| The stable | anchor id `belorgard_stable` (`ValleyMounts.STABLE_ANCHOR`) | **Harrow's Stable** |
| The stablemaster | resident key `maud_harrow` | **Maud Harrow**, stablemaster |
| Price | `ValleyMounts.price_cp("bramble")` | 150 copper (`data/ai/mounts.json` `horses[].price_cp`) |

## Signals (on the ValleyMounts node)

| Signal | When |
|---|---|
| `mount_acquired(slot: int, horse_id: String, how: String)` | the slot now owns the horse. `how` = `"bought"` (paid at the stable) or `"earned"` (`grant_horse`, the quest's reward path) |
| `mounted(slot: int, horse_id: String)` | the slot's player is in the saddle |
| `dismounted(slot: int, horse_id: String)` | the slot's player is back on foot (by choice, to fight, or forced) |
| `horse_stabled(slot: int, horse_id: String)` | left with the stablemaster |
| `horse_called(slot: int, horse_id: String)` | the whistle was heard and the horse set off toward the player |

## Calls prod-quest may make

| Call | Returns / does |
|---|---|
| `owns_horse(slot) -> bool` | the slot owns at least one horse |
| `is_mounted(slot) -> bool` | the slot's player is riding |
| `grant_horse(slot, horse_id := "bramble", how := "earned") -> Dictionary` | **earn path**: gives the horse without coin (`{ok, horse_id, error}`); emits `mount_acquired(slot, id, how)`; the horse waits stabled at Harrow's Stable |
| `buy_horse(slot, horse_id := "bramble") -> Dictionary` | **buy path**: takes `price_cp` from the one purse (`ValleySurfaces` + `ValleyPurse.reconcile` + `ValleyDeeds.reconcile_purse`), `{ok, paid, purse, error}`; with too little coin `ok = false`, `error = "short"`, nothing moves |
| `stable_anchor() -> Vector3` | the stable's use point on the ground (map pin / journal waypoint) |
| `stablemaster_pos() -> Vector3` | where Maud stands now (her schedule) |
| `horse_state(slot) -> Dictionary` | `{owned, horse_id, name, state: "none"/"stabled"/"at_large"/"ridden", pos, stamina}` |
| `set_quest_offer(slot, enabled: bool, text := "")` | while enabled, the stable card shows the quest's "Ask about earning her" choice (it emits `quest_offer_taken(slot, horse_id)`; the quest then calls `grant_horse` when its step completes) |

Extra signal for the earn path: `quest_offer_taken(slot: int, horse_id: String)`.

## What the player does at the stable

Interact (E / pad X) near the stable's use point opens the stable card ("Harrow's Stable"):
- not owned: "Buy Bramble (150 cp)" (disabled with words when the purse is short), the quest's earn choice when
  `set_quest_offer` is on, "Leave";
- owned, horse at large or ridden: "Stable Bramble" (she is led into her stall), "Leave";
- owned, horse stabled: "Saddle Bramble" (she is led out beside you), "Leave".

## Notes for prod-quest
- Map pin: `stable_anchor()`; it is placed at run time by the grounded-props rules near the east highroad at the
  edge of Belorgard (seed 1 coordinates in `docs/slice/prod-mount/README.md`).
- "Ride to the barrow mouth": poll `is_mounted(slot)` and the player's distance to `world.barrow_pos`, or listen to
  `mounted` and check arrival yourself. Mounted travel and the camera are this lane's.
- Skip for returning players: `grant_horse(slot, "bramble", "earned")` is idempotent (a second call is `ok` with
  `error = "already_owned"` and no second signal).
- The horse is saved with the journey (TRVL chunk, subsystem `valley_mounts`): ownership survives Continue, so the
  quest should read `owns_horse` rather than remember it.
