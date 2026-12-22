# Lane N review, part "band" (INBOX_Z 03:00 ET)

Branch `claude/cloud-n-rv-band`, from `claude/cloud-z-all` 8ad22a4b. One e2e test covers all of it:
`game/scenes/valley/n/tests/test_n_band_e2e.gd`. It starts from New Journey, uses keys (E, Esc, F2, F3, move held with
the camera turned) and card clicks, and is registered in `tools/ci/run_godot_headless_ci.ps1` as the last N row. A run
takes about 6 min.

## Already cured on this tree?
None of the four. On the unfixed tree the test shows each fault (see "Before" below).

## Items

**9. A follower offers E all through a fight.** Fixed. `ValleyCompanionLife.interact_candidates` offers no follower
card while `ValleyBandView.foes_engaged` is true. That check covers the valley's fighters and wolves
(`is_player_in_combat`) and the wild beasts (`_wild_foes`).

**Followers stand in front of the hero and hide the people met.** Fixed.
- In FOLLOW, members stand behind and to the side: `side_m` (1.6 m) out from the hero's line, alternating sides, never
  on it (`ValleyWarBand._spots`).
- When the hero has stood still for 0.4 s with a prompt offered, or a card is open, `ValleyBandView.place_spots` turns
  the band toward the one met (`key_use` pick). They stand 1.4 m behind the hero and 2.6 m or more to either side, and
  each place is kept 1.4 m off the lines camera -> person and hero -> person.
- Each member keeps the side he is already on, so nobody crosses behind the hero through the camera's line.
- The one met, if that is a follower, stays where he is.
- The numbers come from `data/ai/valley_weave.json` "band.place".

**"War band 1/6 FOLLOW Morale Steady 78" is a debug line.** Fixed.
- `ValleyBandView` draws a small panel in the HUD's own wash (`hud_iron/wash`) and body font, with words such as
  "Two with you, following; in good heart." A second line appears only when needed: who is down or hurt, wages owed,
  a contract.
- The panel shows when the words change, all through a fight, and for 6 s after a band order key (F2-F5). It is hidden
  under a card.
- The numbers line (`hud_text`) stays for tests behind `ValleyWarBand.debug_numbers` (off). No `game/ui` edit.

**Wild places are "Found" behind trees.** Fixed.
- A place now counts as found only when it is in view (`ValleySight.found_now`):
  - within 32 m;
  - one of 4 rays from the hero's eye to the place reaches it, each marching over the walked ground and meeting no
    static body (trees, craft, props) more than 5 m from the place's point;
  - standing within 4 m always counts.
- Before the flora is sown, `ValleySight.clear_for_places` (called from `ValleyWorld.build`) works out the same plan
  ValleyPlaces will use (`ValleyPlaces.layout`, a refactor of `ensure_plan`).
- It clears a 10 m disc round every place, nest and ground. Trunks then stand 13.5 m off and undergrowth 11.5 m off;
  the test checks that nothing is within 8 m.
- It also clears a lane (`VoxelOverworld.keep_lanes`, 1.5 m plus pad) from a road point. The road point is the nearest
  of the 24 nearest road points that sees the place over the ground, or else the nearest one.
- The work takes about 105-130 ms once, at world build (MEASURE line in the test).
- Seed 11: 16 places, nests and grounds; 13 have a way from a road (3 have no road within 110 m). 12 are seen from the
  road. The waterfall grotto is hidden by the ground from every road, so its way is a 79 m cleared path.

## Shared-file edits (function-scoped)
- `game/combat/warband/valley_war_band.gd`: `_spots` (follow sides + `place_spots` call), `_update_hud` (`debug_numbers`), new var `debug_numbers`.
- `game/scenes/valley/valley_companion_life.gd`: `interact_candidates` (2 lines).
- `game/scenes/valley/valley_economy_binding.gd`: `after_world_ready` (1 line, builds `ValleyBandView`).
- `game/scenes/valley/valley_world.gd`: `build` (1 line before `overworld.build`), new var `place_clearings`.
- `game/world/grammar/voxel_overworld.gd`: new var `keep_lanes`, `_clear_of_keepouts` (lane loop).
- `game/world/wild/places/valley_places.gd` (lane Y):
  - `ensure_plan` split into `layout(landscape, session)`;
  - `_settlement_row` -> static `_home_row`;
  - `_discover` uses `ValleySight.found_now`.
- `data/ai/valley_weave.json`: new section "band".
- New: `game/scenes/valley/n/valley_band_view.gd`, `game/scenes/valley/n/valley_sight.gd`.
- No saves touched.

## Tests
Command (from `game/`, inside the slot script):
`godot --headless --path . --script res://scenes/valley/n/tests/test_n_band_e2e.gd`.

- **Before** (the hooks reverted, the new files present but unused; log in the scratchpad): 15 passed, 15 failed. The
  failures:
  - flora within 8 m of 10+ places (the hillfort had a tree at 0 m);
  - weir and cave mouth hidden from the road by trees;
  - the grotto's way blocked;
  - found at 14.8 m behind a solid;
  - no panel in words, and F3/F2 brought no panel;
  - Maren at lateral 0.0, 2.6 m straight behind;
  - 0.82 m off the hero->Hilda line;
  - "[E] Speak with Sister Maren" and "...Vespera" offered in the fight, and E opened Maren's card;
  - no fight panel.
- **After** (`a250dfd3`): 29 of 30. The one failure was in FIGHT: "Speak with Sister Maren" was seen after the fight
  had ended, because the test listened past the fight. Fixed in the test at `428e031d` (it now listens only while
  `foes_engaged`). That run is not yet confirmed; see below.
- **Planted faults** (one run, data/code plants, reverted after):
  - plan worked out with no session -> "stands where cleared" FAIL (7 places off);
  - the hidden walk: an older one-wall version let it be found from the side, so it is now a ring of 7 panels open
    only toward the step aside.
  - Not demonstrated because that run timed out: `show_s=999` (calm hide) and `back_m=-1, aside_m=0, clear_m=0` (MEET
    lines and camera ray). The before run does demonstrate MEET's line check.
- **Kept green:**
  - `test_m_battle_live` 29/29;
  - `test_life_companions` 11/11;
  - `test_m_warband_live` 39/40: TWENTY 11.21 ms against < 8 ms per band tick for 20 members, measured at load ~4 on
    a shared box. The baseline on this machine is not measured; see next steps.
- Lints: `input_lint --strict-raw` 0, `theme_lint` 0/0 (baseline 12978), datalint 0/0/0.

## What the PC should photograph
1. New Journey seed 11, first morning. Recruit Sister Maren (E, Join) and Vespera (hear, answer "share", Join). Walk
   to Hilda Hearthguard in town (about -29, -17) and stand facing her for 2 s. Shoot with the prompt up, then with her
   card open: both followers at the hero's sides behind him, Hilda unhidden. Also shoot the panel at top left
   ("Two with you, following; in good heart.").
2. Walk the road out of town: the followers trail to the side.
3. The cave mouth at about (24, 156) from the road at about (-9, 122), and the hillfort: a clear disc and a lane from
   the road, "Found" only once in sight.
4. At the crag camp (-42, 172) in the fight: no "Speak with" for a follower, and the panel is up.
