# B1 entrances: a mouth at every dungeon site, into its own dungeon and back (lane claude/cloud-d-entrances)

Branch `claude/cloud-d-entrances` from `claude/cloud-d-places` dff6cef5 (integration 07954815 + the places fix).
Step 2 of `docs/slice/dungeon-roster/PROPOSAL.md`. Region flag only (`REALM_REGION=1`); region off is byte-equal.

## 1. What was wrong

Cloud F's entrances (SETTLEMENTS.md section 14) stood only where the ground was calm (1 of 3 sites on seed 1), every
mouth led into the one barrow (slot 0), the mouth gone in by was not saved, and the exit toast said
"Returned to Belorgard Valley Hamlet".

## 2. What changed

- **Roster per world (proposal step 1).** `RegionSites.plan` computes `design.dungeon_roster`
  (`DungeonRoster.plan(plan.sites, seed, resolve_knobs(), load_kinds())`): one spec and one dungeon slot (1..N) per
  dungeon site. Slot 0 stays the Hollowbone Barrow at Belorgard.
- **One mouth per dungeon site.** `RegionSites.plan_mouths(design)` (called through `SettlementPlanner.plan_entrances`,
  first thing in `plan_all`, as before) places each spec's piece on its site as a site of kind `entrance`: its pads
  (the piece's footprint, levelled; a dirt forecourt where the mouth is) go into `design.site_pads`, its piece is built
  by the block that holds it, on that block's worker, like every site's craft (`RegionSites.build`). Rough ground is
  levelled by the pad (apron grows with the relief); past 8 m of relief the calmest spot within 24 m is taken. Records
  in `design.entrances`: `{id, plan_site, poi, slot, pos, rot, y, mouth, out, seed, piece}`.
- **The piece** is chosen by ONE function, `RegionSites.entrance_piece(spec) -> {type, half: Vector2, forecourt_m, seed}`.
  Until the dungeon thread's pieces by site kind land it is the barrow arch Belorgard's portal is (settlement rules'
  `entrances`), on seed 59 for all: one prefab, grown once.
- **The trigger.** The mouth is an `InteractPick` candidate (`kind "dungeon_mouth"`, reach 3.5 m, prompt
  "[E] Go down into the <place>"); the old fallback line in `action_context_interact` stays. `SettlementEntrances.enter`
  records, per player slot, the way out (0.75 m past the mouth, facing out), the place's name and the dungeon slot;
  `action_toggle_dungeon` sets the player down at `ValleyWorld.dungeon_entry(slot)` (after `ensure_dungeon`), and the
  way out at that mouth, facing out. Toasts (cloud F's `enter_line` / `out_line`, kept through the merge of
  integration 28a14763): "Entered the <place>", "Came out at the <place>".
- **The place's name** (`SettlementEntrances.place_name`): the site's POI name and the nearest outlying settlement
  (cloud F's `site_name` / `near_name`, never Belorgard): "Haunted Manor near Evilmund"; the POI name alone when there is none.
- **Saves.** The schema 2 player record gets an optional `mouth` `{id, pos_mm, yaw_mrad, place, slot}` when the player
  is in a dungeon entered by a mouth (region on). A load inside slot N: `restore_place` makes slot N stand
  (`ensure_dungeon`), the player is set down there, and the way out is still that mouth. Records without it load as
  before (docs/SAVES.md row updated; no schema change).

## 3. The call asked of the dungeon thread (to be agreed through STATUS_DUNGEONS.md)

```
## Slot N's dungeon, standing: a Node3D whose origin is ValleyWorld.dungeon_origin(slot); built from `spec`
## (DungeonRoster.build(spec, gore): volume, collision, meshes, water, lights, occupants) on first call, the same node
## after. Main thread; may wait on a prefetch. Slot 0 returns the Hollowbone Barrow. null when nothing can stand there.
func ensure_dungeon(slot: int, spec: Dictionary = {}) -> Node3D

## Where a body going into slot `slot` is set down (world): origin on the entry floor, basis -Z facing into the dungeon.
func dungeon_entry(slot: int) -> Transform3D
```

Both exist on this branch in `valley_world.gd` as the thin fallback: `ensure_dungeon(N)` puts the barrow again at slot
N's origin (its collision, meshes, water and lights shared, not rebuilt; no occupants), and `dungeon_entry(N)` is the
barrow's entrance moved to slot N (identity basis). Their step 3 replaces the two bodies, keeps the signatures.
Also theirs, read by this lane: `query_water_y` now asks `dungeon_origin(dungeon_slot_at(pos))` (one field today);
`entrance_piece(spec)` is the place for their five entrance pieces by site kind. Helper on this branch:
`ValleyWorld.roster_spec(slot) -> Dictionary` (the roster's spec; {} for slot 0 and region off). Integration's
`static var ValleyWorld.dungeon_spec` (roster_sheet.gd builds a spec in slot 0 for pictures) is untouched.

## 4. Shared files and functions edited

| File | Owner | Functions |
|---|---|---|
| `game/scenes/valley/valley_world.gd` | PC | `roster_spec`, `ensure_dungeon`, `dungeon_entry` (new), `restore_place` (2 lines), `query_water_y` (1 line) |
| `game/scenes/valley/living_valley.gd` | PC | `interact_candidates` (mouth candidate), `interact_prompt`, `use_interact_target` (one case each), `action_toggle_dungeon` (way in, way out, facing, toasts) |
| `game/scenes/valley/valley_economy_binding.gd` | PC | `capture_player_slot`, `apply_restored` (the mouth in and out of the record) |
| `game/scenes/valley/valley_economy_save.gd` | PC | `validate_player_slot` (optional `mouth`) |
| `game/world/settlement/settlement_planner.gd` | F | `plan_entrances` (now `RegionSites.plan_mouths`) |
| `game/world/settlement/settlement_entrances.gd` | F | `STEP_OUT_M` 1.5 -> 0.75, `enter`, `way_back` (via new `leave`); new `bound_for`, `way_in`, `place_name`, `to_save`, `from_save`, `validate_save` |
| `game/world/region/region_sites.gd`, `region_design.gd` | D | `plan` (roster), new `roster_of`, `entrance_piece`, `plan_mouths`, `_mouth_at`; `dungeon_roster` var |

Not touched: `region_pager.gd`, `voxel_overworld.gd`, `voxel_terrain_field.gd`, `launcher.gd`, shipped caches.

## 5. Views to photograph (seed 1, `REALM_REGION=1`, new journey, 10:00; eye 1.7 m over ground)

| # | Camera x, z | Facing | What should show |
|---|---|---|---|
| 1 | 779, 120 | east (+x) | the arch of the Haunted Manor (slot 1), mouth at 791, 120 (y 43.5); E: "Go down into the Haunted Manor near Evilmund" |
| 2 | -880, 298.7 | south (+z) | the arch of the Abandoned Mine (slot 2), mouth -880, 310.7 (y 46.0) |
| 3 | -819, -160 | west (-x) | the arch of the Ruined Tower (slot 3), mouth -831, -160 (y 56.0) |
| 4 | after E at 1 | - | inside, at 8201.2, 2.5, 521.3 (slot 1: the barrow again, no occupants yet) |
| 5 | after E again inside | - | standing 0.75 m out of mouth 1, facing west, away from the arch; toast "Came out at the Haunted Manor near Evilmund" |

## 6. Gates (Linux headless)

After merging integration 28a14763:

| Gate | Result |
|---|---|
| `test_region_entrances` (new) | PASS 35 of 35, 0 SCRIPT ERROR |
| `test_region_places` / `sites` / `pages` / `callers` | PASS 31 / PASS / PASS / 15 of 15, 0 SCRIPT ERROR |
| `test_settlement_planner` / `places` / `reasons` | PASS / PASS / PASS 53 of 53 |
| `test_player_words` | PASS |
| `test_region_safety` | 81 of 83: W1 (a cold arrival at 600, 100 not live in 60 s). The same 2 fail with the mouths taken out (plan_entrances returning []), so not this lane's; before the merge it was 83 of 83 |
| region off `load_digest_probe` | before the merge ALL 3e95bf4336ff5bad (every part equal); after it ALL d1045a9eba39e530, equal to bare integration 28a14763 (its mesh and tree moved) |
| `data_tools_ci.sh` (datalint, save_audit, fork_drift ...) | 55 of 55 |

No shipped cache changes (Belorgard untouched; the mouths' arch is one region prefab).

## 7. Not done

- The dungeon in slot N is the barrow again with no occupants (step 3 and step 4 are the dungeon thread's and the
  combat lane's). The HUD's place name, music and captions inside still say Hollowbone Barrow in every slot.
- The first arrival at a site on a cold start was held 148 s headless (the block waits for every site prefab to grow:
  the sitecost lane's pager work), later ones 1 to 3 s.
