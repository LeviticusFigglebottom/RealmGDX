# Feel pass: gear tone, poses, first person, combat numbers, camera

Branch `claude/overhaul-feel`, cut from `claude/overhaul-integration` at `c21e2a5`. Second round on the Gear and
Camera/combat tracks after they merged. `before/` is the integration baseline, `after/` is this branch; both
are real-game frames from `game/tools/visual_audit/capture_contact_sheet.gd` at 1920x1080, reduced to
256-colour PNG. No staged showcase scene is used.

Tone line the images were judged against: whimsical, but not cartoony; serious and dark fantasy in some
places, beautiful and regal in others.

## What changed

**1. Tone.** The hero read as a toy for three reasons, none of them his proportions: a brimmed kettle hat that
made his head 9 voxels wide and 11 tall, saturated dyes with a saffron cross and brass edging, and per-voxel
speckle on mail and plate. All three are gone (`game/rig/gear/gear_layers.gd`, rewritten).

- Ramps are road-worn and authored dark and grey, because the valley's noon sun lifts a mid tone by about 40 %:
  madder, woad, undyed wool, oiled leather, hide, dull iron, mail, rust, latten.
- Soldier (default): quilted sleeves, mail collar, short madder surcoat with a three-voxel undyed chevron, iron
  spaulders, a nasal helm over a mail coif painted on the head (no added height).
- Knight: plate drawn plate by plate, each with a lit top edge, a flat face and a dark line where the next plate
  starts; a bascinet with a dark sight and one latten brow band. No speckle.
- Traveller: laced leather jerkin over undyed wool, woad mantle, bare head and hands.
- The heater shield has a blackened rim, a weathered madder field and a five-voxel undyed chevron; blades are a
  dull grey with one lit edge; fittings are pewter and scaled iron, not brass.
- Proportions were measured against 60 villagers and not changed: the hero is 26 voxels tall with an 8-voxel
  head and an 11-wide torso; villagers are 25 to 28 tall, head 8, torso 9, 11 or 13. Scale stays 1.0.
- Guards, the duelist and (when asked for) bandits are dressed through `GearLayers` in
  `NpcAssembler.build_rig_desc`: kits `watch`, `sergeant`, `outlaw`. Their own tabards are kept and mapped by hue
  to the worn ramp.

**2. Poses.** One-handed rest is a low guard, blade down and forward (`05a`, `04a-d`). The bow rests at the hip,
off the face (`06d`); `06f` is a held draw taken from the real action state machine (draw amount 1.00) and
`06g` is the same draw through the game's own third-person aim camera, where the bow stands clear to the
right of the hero's head.

**3. First person.** `game/rig/view_model.gd` has per-family frames: forearms rising from the bottom corners,
the weapon in the right hand, a strapped shield on the left forearm, the bow in the left hand with the right
on the string. Frames `13a` to `13f`. The valley passes the active shield to the view model.

**4. Combat numbers.** Reach is the measured tip of the voxel weapon
(`docs/combat-profiles/measured_reach.json`): dagger 0.90, staff 1.00, mace 1.10, longsword 1.15, arming sword
1.25, battle axe 1.25, falchion 1.30, dane axe 1.35, lucerne 1.45, spear 1.55, halberd 1.70 m. The hit cone is no
wider than the blade sweeps. Third-person swings step forward by `lunge_m`. The lucerne hammer has its own
weapon row.

**5. Camera.** Five new prefs (third-person FOV, shoulder offset, distance, lock-on toggle, aim assist), third
person as the default view, first-person FOV 62. Figures between the lens and the hero dither out
(`ActorFader`, one instance uniform, no extra draw). The right stick switches lock-on targets.

**6. Cleanup.**

- Deleted: `RigParts.apply_visual_craft`, `set_craft_layers`, `get_craft_meshes`, `clear_craft_caches` and
  their three callers; RigActor's own two-handed reach (the pose's `gear_ik` does it); the loft, bevel and
  triplanar-material code in `weapon_mesh_factory.gd` (394 lines).
- The fire arrow's ember and the spell bolt's tracer are cubes on the 1/16 and 1/32 m grids.
- Telegraph amber is `(1.0, 0.52, 0.04)` on a soot cube, so it reads on sunlit grass (`11a`). The ring is round
  the weapon shoulder from a boom's length and sinks to the enemy's feet when the eye is inside 2.6 m, so in
  first person the face and weapon are clear (`11c`).
- Block spark: 6 cubes of 3 voxels and a 4-voxel contact flash (`11b`).
- Burst cubes closer than 0.9 m to the eye are not drawn, and an arrow lodged in the player's own body is on
  the layer his first-person camera skips.

## Gates

| Gate | Result | Number |
|---|---|---|
| `gear_clearance` probe | PASS | 2,025 rows, 15 items, 0 pairs past the limit, deepest 1.0 voxel, 0 smooth meshes, 0 Craft_* nodes |
| `rig_scale` probe | PASS | 0 non-uniform character scales |
| Hero draw calls (`draw_call_calibration.gd`) | PASS | 2 mesh instances; 16 calls with the shadowed sun (was 20), 4 without |
| Valley at spawn, 1080p High | PASS | 232 calls (budget 350; was 255) |
| G-9 view-model coverage (`game/rig/tests/test_viewmodel_coverage.gd`) | PASS | 32 frames (12 weapons, 4 also with the heater; ready and block, bow rest and drawn): worst 14.4 %, limit 15 %; crosshair clear in all 32 |
| `framing.py check` | PASS | 0 errors, 0 warnings, 20 info |
| `input_lint.py --strict-raw` | PASS | 122 actions, 0 schema errors, 0 raw-key matches in 664 files |
| `mouse_capture_lint.py check` | PASS | 0 errors, 0 writes outside the owner |
| `shortcut_clash_lint.py check` | PASS | 0 errors, 0 warnings |
| `raw_rng_lint.py check` | PASS | 0 / 0 |
| Player singleton lint | PASS | 215 files, 0 hits |
| `test_projectile_aim.gd` | PASS | 14 checks, 0 failed |
| `gear_grids.py check`, pytest | PASS | 0 errors; 35 passed |
| `profiles.py check` | PASS | 0 errors, 0 warnings |
| `core` headless CI | PASS | 16 / 16 |
| `overhaul_checks_ci.sh` | PASS (report-only) | exit 0; its `road_vignettes` and `ui_layout` rows FAIL and are the World and UI tracks' |
| `data_tools_ci.sh` | PASS | 50 / 50 (after refreshing `docs/FORK_DRIFT.md`) |

Other headless tests run on this branch: `test_overhaul_p5_locomotion` 19/0, `test_overhaul_p6a_weapons` 32/0,
`test_overhaul_p6b_live_combat` 10/0, `test_overhaul_p2_perf_and_viewmodel` 158/0,
`test_combat_feedback_vfx` 14/0, `test_actor_fade_and_stick` 45/0, `test_figures` 95/0,
`test_hamlet_integration` 61/0, `test_m13_depth_integrated` 61/0.

## What still fails or is not done

- `game/actors/player/tests/test_rig.gd`: 174 checks, 6 failed (`turn_in_place` x2, `directional` x4). The
  combat half of this pass ran the same test on the untouched base commit and got the same six.
- `game/rig/tests/test_swing_contact.gd`: 30 checks, 6 failed, all "negative control" rows that expect a swing
  to miss when sub-stepping is off and now see it land; reported as the same six on the base commit. Neither
  test is in a CI profile.
- Bandits in the valley are not in the outlaw kit. `valley_combat_encounters.gd` (AI track) builds them with
  roles `guard`, `artisan` and `farmer`, so `turn_bandit` shows the watch kit. `turn_outlaw_kit` is the outlaw
  kit on a figure the capture tool builds through `NpcAssembler`; it is not a valley spawn. Request filed.
  - **Correction (2026-12-16, lane docs-sync; PC lead decision on plan Q10): stale.** On the merged head all three
    watchtower bandits are built with role `bandit` and `gear_kit` `outlaw` (`game/ai/tests/test_ai_round_three.gd`
    R3-Q10-01), and their blows land through `RigActor.receive_hit` (R3-Q10-02, 21 of 21; suite 9/9, core list;
    `docs/visual-audit/ai/README.md` round three, row 9). The two failing-test bullets above are also closed: WS10
    made `test_rig` 174/0 and `test_swing_contact` 30/0 and put both in the core list (`docs/slice/ws10/README.md` §1).
- Inn patrons are not `VillagerBodyBuilder` bodies; `GearLayers` does not dress them and they are unchanged
  (`before/turn_patron` has no after).
- `before/` has no guard, duelist or outlaw turnaround, so those three after images have no pair.
- `valley_combat_encounters.gd:1365` raises "Trying to cast a freed object" every tick once a marksman's arrow
  has been freed (255 errors in the long capture run). AI track file; request filed.
- A rust-coloured block appeared at the top left of `11c` in two of five first-person capture runs, in the same
  place both times. The near-eye cull removed a second block from the bottom of the frame. The arrow-layer fix
  is aimed at the remaining one, on the reading that it is a marksman's arrow in the player's chest. That
  reading is not confirmed: the one run taken after the fix did not have the hit that produces the block, so
  no frame shows the fix working.
- `test_unified_playable_audit`: 27 / 28. The failure is `MENU_UX`, "MainMenu exposes visible direct-entry
  buttons for Living Valley, Belorgard Hamlet, and The Sunken Flagon". The main menu is a UI-track file this
  pass does not edit; the failure was not checked against the base commit.
- `test_grand_full_game_e2e` did not finish inside a 150 s limit; it had printed one failure by then, `G02`
  (main menu theme wizard), also in the main menu.
- The camera FOV row keeps its 55 to 110 range (the combat spec asked for 55 to 90).
- 1 % lows were not measured in this pass; the draw-call numbers above are the performance evidence.
- The staff at rest still crosses the hero's face from the front (`06e`); only the bow was in scope.

Requests to other tracks are in the shared `requests/feel.md` beside the track worktrees.
