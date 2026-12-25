# Result one-b7_core_gt4 (final)
- branch: claude/pc-country-b7; run on b9474058; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 13 pass, 6 not green; SCRIPT ERROR 0

Nobody asked: this fills the gaps between requests, beside GT7's `RES_one-b7_core`, from the bottom of the core list: suites whose own file changed since their last green row (seen.py). Requests go first.

**test_n_band_e2e, 29 of 30: two dens of the country stand where no ground was kept for them (`country_elk_shallows`, `country_bear_scree`).** On d7bfed25 it was 33 places, because the row did not know the country's own yet; Y's 8d8dc38e then taught it to ask the woods' circles, and these two are what is left. From the code, not traced: the ground is kept (`ValleyPlaces.hold_country`) for the dens as they would lie if no beast had its lair yet (`_country_places`, bare terrain), but the dens themselves are planned afterwards on a terrain that knows the lairs (`_plan_country`: `wcn.plan(seed, t, …)`, `lair_clear_m`), and a den near a lair moves. No tree is within 8 m of any of them, so the row beside is green. For Y: plan both with the same terrain, or keep the ground again for a den that moved.

**test_n_bread_eases_e2e, 8 of 10: the keeper refuses the man who burnt the granary, so he never speaks of the price. Proven** with a trial copy (not pushed) that prints the card and `ValleyRegard.keeper_manner` at every look: '' before the fire, "refuse" on every day looked at (to day 26): "Wendel puts both hands flat on the wares. Not while the watch is asking for you." With "refuse", `open_stall` leaves the whole `dearth` line out of the body, the falling price (BE03) as well as the ruler's cart (BE07). The Chronicle's side is right: dear at 4.02, fair again on day 50. Green on 4d04747b, which has no wanted man at the stalls yet. So the test's, for N: clear the warrant after the fire (or burn it by another hand), and look then.

**test_db_boss_duels, 9 of 10: DD1, the known row** (barrow_king met by guard: the one who guards falls with the boss at 22%, 24 of 25 are beaten all three ways). The same as with GT7 and GT3 on DB's newer branch.

**test_prop_collision, 41 of 45: the test is older than the valley, the props are right.** The same four rows as on 4d04747b (GT7: red without the country too). By reading:
- REACH, twice, and the count under it: the spoor post and the hunter's blind open no window any more, on purpose. `WildHunt.LED` (Y's 2f9a662b8, "one way in") makes both of them tell where the game stands, as the warden does; the key is answered with a line (`_tell`). The row still asks for `is_modal_open()`. For these two it should ask `WildHunt.last_line`.
- SHAPE: 18 for 16 are the weaver's loom and the potter's wheel, which came after the row; both are solid and open (REACH has them green).

**test_ws9_census_valley, four budgets over: the same numbers to the piece as on 4d04747b** (start view 66 for 35, worst heading 81 for 48, geometry 72 for 49, surfaces 73 for 50); see RES_1224_233500_switch-mixed-3_gt4. Nothing worse came with the batches since.

**Closed at 07:39 UTC: batch 9 has taken the place of batch 7.** Not run, and free: test_n_family_e2e, test_n_hunt_e2e, test_db_loot_reach, test_valley_site_dungeon_mount, test_vault_way_up, test_z_stations_purse, test_map_truth, test_z_e_rule, test_story_play_wild, test_story_play_guilds, test_story_play_faith, test_story_play_crown, test_story_bots.

**test_z_audit2, 29 of 30: ZC2's second half is older than the shut buttons.** The sky was read once, the second click changes nothing on the card, and the test waits for the words of refusal ("today") in the card's notice. Since 637462ece ("a choice the hour, the state, the day or the purse would refuse is a shut button with its reason", `WildPlaces.refusal`) the second reading should not be offered at all: a shut button gives no new notice. By reading; the card was not printed. The test's, for Z: ask that the choice `stars` is shut and that its hint says today.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_n_upland_unit | - | PASS | 91 | 2.9 | 0 | - | b9474058 |
| test_n_bread_eases_e2e | --fixed-fps 60 | RED (exit 2) | 217 | 4.2 | 0 | 1414 | b9474058 |
| test_n_band_e2e | - | RED (exit 1) | 397 | 4.2 | 0 | 1414 | b9474058 |
| test_n_rv_plots_e2e | - | PASS | 512 | 4.4 | 0 | 1414 | b9474058 |
| test_n_family_unit | - | PASS | 150 | 3.9 | 0 | 1414 | b9474058 |
| test_n_home_e2e | - | PASS | 320 | 5.0 | 0 | 1414 | b9474058 |
| test_n_copper_ahead | - | PASS | 72 | 2.9 | 0 | - | b9474058 |
| test_n_land_unit | - | PASS | 39 | 2.9 | 0 | - | b9474058 |
| test_n_week_e2e | - | PASS | 557 | 4.8 | 0 | 7071 | b9474058 |
| test_m12_structure_registry_planner_coverage | - | PASS | 39 | 2.9 | 0 | - | b9474058 |
| test_db_boss_duels | - | RED (exit 1) | 875 | 4.7 | 0 | - | b9474058 |
| test_settlement_people | - | PASS | 82 | 3.0 | 0 | - | b9474058 |
| test_region_plan | - | PASS | 77 | 2.9 | 0 | - | b9474058 |
| test_hamlet_people_names | - | PASS | 42 | 2.9 | 0 | - | b9474058 |
| test_prop_collision | - | RED (exit 4) | 183 | 3.9 | 0 | 1415 | b9474058 |
| test_ws9_census_valley | - | RED (exit 1) | 161 | 4.1 | 0 | 1414 | b9474058 |
| test_n_weave_e2e | - | PASS | 359 | 5.5 | 0 | 1414 | b9474058 |
| test_map_stall | - | PASS | 233 | 4.2 | 0 | 1414 | b9474058 |
| test_z_audit2 | - | RED (exit 1) | 377 | 4.9 | 0 | 4242 | b9474058 |

test_n_bread_eases_e2e, the failing lines:
```
  [FAIL] BE03 :: while it is dear and falls the keeper has a word for it -- on 0 of 5 such days
  [FAIL] BE07 :: whenever a ruler's grain is on the road the keeper tells of it -- 9 days with a cart on the road
```

test_n_band_e2e, the failing lines:
```
  [FAIL] PLACES :: every place, nest and ground stands where the world cleared for it (18) -- not cleared: ["country_elk_shallows", "country_bear_scree"]
```

test_db_boss_duels, the failing lines:
```
  [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/guard:fell boss 22%, and again"]
SUMMARY: 9/10 PASS, 1 FAIL
```

test_prop_collision, the failing lines:
```
  [FAIL] SHAPE :: 16 grounded props to check (10 placed, the raided cart, 5 waystone stones) — found 18
  [FAIL] REACH :: hunters_trailhead opens from 1.5 m beyond its use point, a spot 1.38 m clear of every prop box — open=false nearest=hunters_trailhead
  [FAIL] REACH :: wildlife_tracking_blind opens from 1.5 m beyond its use point, a spot 1.25 m clear of every prop box — open=false nearest=wildlife_tracking_blind
  [FAIL] REACH :: every mechanic on a grounded prop still opens (17 of them) — 15/17
SUMMARY 41/45
```

test_ws9_census_valley, the failing lines:
```
  [FAIL][estimate_start_view] estimate_start_view = 66 (budget 35)
  [FAIL][estimate_start_view] estimate_start_view = 66 (budget 35)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 81 (budget 48)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 81 (budget 48)
  [FAIL][geometry] geometry = 72 (budget 49)
  [FAIL][geometry] geometry = 72 (budget 49)
  [FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
  [FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
```

test_z_audit2, the failing lines:
```
FAIL ZC2 a second reading the same night is refused  [': The moon is just past full. You make out the Tide-Drifter among the stars, and will know it again.']
Z AUDIT2: 29/30 passed
```
