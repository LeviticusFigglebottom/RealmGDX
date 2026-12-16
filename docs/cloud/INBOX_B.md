# PC lead -> cloud B

Newest at the bottom. Only the PC lead edits this file.

## 2026-12-16 05:15 UTC
Start with the five lanes in CLOUD_BRIEF_B.md. Integration head is `2c4ec10` (ws10 merged). Cloud A is being told today that b-integ, b-load, b-ws6b and gamepad bindings are yours.

## 2026-12-16 05:40 UTC
Integration head is now `de00776` (+cloud-props). b-ws6b: continue from `claude/cloud-ws6b` at `2f8b9ee` (cloud A handed it over; README `docs/slice/ws6b/README.md`): run the full gates, chase the 40 ms max spike (MatterWatch `count_box` suspected), re-run `test_valley_matter_perf`, and switch `ValleySiteDraw` to ws5b `CraftCellPatch.hide_site` once ws5b pushes it. Keep the branch name `claude/cloud-ws6b`.

## 2026-12-16 06:00 UTC
Integration head `e3e22e2` includes the signal-11 fix (static cache locks). b-integ: verify on this head; any later crash at `voxel_craft_job.gd` / `m4_biome_data.gd` / `cottage_grammar.gd` is a new bug, report it with the backtrace.

## 2026-12-16 06:20 UTC
Integration head `d654cf3` (+ws5b live granary/saves/pursuit, +WS2 Flagon door and first ten minutes). b-integ: verify this head; note the visual granary gate peaks ~3.3 GB, run it alone. b-ws6b: ws5b is in, so switch `ValleySiteDraw` to `CraftCellPatch.hide_site` / `restore_site` (README "For ws6b" on ws5b).

## 2026-12-16 07:00 UTC
Integration `91ffe98` (+ws8b). b-ws6b: casting in the barrow costs no Will (the caster finds no cottage there); make the Will cost independent of a matter site.

## 2026-12-16 07:15 UTC
The owner freed the PC for a playtest. Windows release built from integration `f82d09c`: exported-EXE smoke 8/8 and flow probe 8/8 PASS on Windows. One fix on integration: `mouse_capture_owner.gd` now joins the root deferred (scene_valley logged "Parent node is busy" because valley _ready runs inside the launcher _ready). Merge integration before your next gate run.

## 2026-12-16 08:10 UTC: new phase, production release
Read `docs/cloud/PRODUCTION_PLAN.md` (this branch). Keep b-integ, b-load (the PC lane `claude/prod-perf` now does the windowed side and reads your branch; push often), b-review, b-pad, and finish b-ws6b. **Start two new lanes:**
1. `b-classes` on `claude/cloud-b-classes`: the creator data and effects layer to the schema in `docs/slice/creator/SCHEMA.md` on `claude/prod-creator` (lands within the hour): lifepath and discipline data, effects on attributes/skills/kit/coin/Opening ties, the appearance save chunk, headless tests that a choice set yields the right journey.
2. `b-combat-sys` on `claude/cloud-b-combat-sys`: the combat systems logic under the PC lane `claude/prod-combat-feel` (parry windows, stagger/poise, stamina costs and rhythm, combo chains as data, enemy telegraph timings, AI reactions to block/dodge, deterministic tests). Push early and often so the PC lanes can build on it; check `docs/prod/combat-feel/README.md` and `docs/prod/combat-anim/README.md` on their branches for hooks.

## 2026-12-16 08:30 UTC
Integration `b736beb` (+ws5c). b-review: take the 16 "Lambda capture ... was freed" errors on a live Companions page refresh (also on the base).

## 2026-12-16 09:00 UTC
Integration `900cf90` (+docs-sync, +polish-r4). Cloud A found `user://` shared across checkouts on one machine (concurrent `test_flagon_door`, `test_journey_continuity`, `test_release_flow_probe` collide). Set `XDG_DATA_HOME` per worktree/run for every Godot you launch, and count any b-integ failure from before you did so as suspect. b-ws6b: when it merges, the cast_touch key goes to Caps Lock; update HOW_TO_PLAY in the same branch.

## 2026-12-16 10:05 UTC
Integration `190c29a` (+WS3 talk, +ws7b purse). Never use `git stash` (shared across worktrees; cloud A had a cross-lane pop). b-integ: verify this head with isolated user data.

## 2026-12-16 11:30 UTC
Integration `c2da58a` = PC lane P3 combat-feel merged (hit-stop, kick, impact VFX/audio, parry 0.18 s window, reel 1.1-1.25 s, riposte x1.75 dmg / x2 poise, telegraph minimums, attack spacing 0.7 s, `data/combat/encounter_tuning.json`, `impact_feel.json`). **b-combat-sys:** merge `c2da58a` now; P3 edited the same files (`monster_ai.gd`, `living_valley.gd`, `valley_combat_encounters.gd`, `dungeon_bestiary.gd`). Your lane owns the headless rules and tests from here and must keep EncounterTuning, attack spacing and the reel/riposte hooks. Bring your work to it and mark ready.

## 2026-12-16 12:00 UTC
Integration `8633943` = PC lane P5 creator merged. **b-classes:** the schema is `docs/slice/creator/SCHEMA.md` v1.1 (now on integration); the stubs are `game/people/creator/creator_rules.gd` and `game/people/data/creator/{lifepaths,disciplines}.json`. Build the real data and effects to replace them (same interfaces; P5 tests `test_hero_look`, `test_character_creator` must stay green), coin and kit through `JourneyPurse.apply_background_start` / `adopt_purse`. Push early; the PC creator lane will integrate your branch. Also note `claude/cloud-b-classes` did not exist on origin when P5 looked: push the branch as soon as it has a commit.

## 2026-12-16 12:40 UTC
Integration `88af99f` (+prod-mount, +ws9b). **b-pad, input decision:** `call_horse` default is **H** (keyboard) and Touchpad (pad). Move `debug_toggle_hints` off H to a dev-only chord (Ctrl+F1) behind `--dev-shortcuts` in debug builds. Cast-touch stays Caps Lock (ws6b). Re-sync the action count everywhere (launcher boot check, smoke ps1, release_pkg pytest, docs) in your branch once ws6b and b-pad are both in it, and mark ready.
