# Result 1230_sp-whole_gt12 (part, 23 to come, by GT12, 20:59 UTC)
- branch: claude/lead-r29-build @ e7710a3ffb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **13 pass, 4 not, 23 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**GT12 holds: test_life_births_deaths, test_n_tavern_e2e, test_play_log, test_sk_bars, test_story_fight, test_town_own_week, test_w_fix_ruler_live, test_war_lose, test_homes_enter, test_kin_greets_ruler, test_n_hunt_e2e, test_town_near_places, test_dg_country_build_e2e, test_life_companion_falls, test_n_cold_e2e, test_siege_own_town_faults, test_w_court_live, test_war_band_journey, test_dg_hamlet_e2e, test_config_live_quests.again, test_sk_acts.again, test_take_over_anyone.again, test_wild_scenic_stand.again.** What is not named here or below is free.

Part 6 of 6 of the whole measure (SP, 18:05 UTC), on e7710a3ffb: d972e8f90c with baked caches. Requests go before it.

**test_sk_acts, two rows, whole:** ACT1 (planted) and ACT7 (forward and the jump key at a 1.4 m wall: he does not get up: pulled up 0). ACT7 is about the player's own climbing, so its repeat alone and a look matter.
**test_take_over_anyone TA01:** the pages of the town's people do not hold everybody once: [1223, 14, 1209, 24, 1200].

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_bow_draw | e7710a3f | pass | 87 | 3.5 | 0 | 2 |
| test_camp_days_e2e | e7710a3f | pass | 584 | 4.2 | 0 | 1 |
| test_config_live_quests | e7710a3f | **FAIL** rc=1 | 50 | 3.0 | 0 | 2 |
| test_creator_pregens | e7710a3f | pass | 56 | 3.1 | 0 | 2 |
| test_enlist_serve | e7710a3f | pass | 347 | 4.9 | 0 | 1 |
| test_life_inheritance | e7710a3f | pass | 686 | 4.9 | 0 | 1 |
| test_life_permadeath | e7710a3f | pass | 773 | 5.8 | 0 | 1 |
| test_n_family_e2e | e7710a3f | pass | 387 | 5.8 | 0 | 1 |
| test_pleas_live | e7710a3f | pass | 245 | 4.6 | 0 | 1 |
| test_sk_acts | e7710a3f | **FAIL** rc=1 | 235 | 4.8 | 0 | 1 |
| test_sk_magic_binding | e7710a3f | pass | 532 | 5.1 | 0 | 1 |
| test_sk_magic_rain | e7710a3f | pass | 155 | 4.3 | 0 | 1 |
| test_sk_river | e7710a3f | pass | 261 | 5.0 | 0 | 1 |
| test_take_over_anyone | e7710a3f | **FAIL** rc=1 | 299 | 4.8 | 0 | 1 |
| test_town_givers | e7710a3f | pass | 300 | 4.7 | 0 | 1 |
| test_wild_scenic_stand | e7710a3f | **FAIL** rc=1 | 1616 | 5.5 | 0 | 1 |
| test_z_view_kept | e7710a3f | pass | 253 | 4.7 | 0 | 1 |

**test_config_live_quests** @ e7710a3f (rc=1, 50 s)
```
CHECK FAIL quests.director_strength: off against normal changes the valley's quests over 14 days 2 quests, 0 nudges, 1 spawned: [["feud", "active", "simmer", 0, "", 3, false, 1038240, "missing_person@1041000", ""], ["lost_item", "active", "simmer", 0, "", 2
TEST config_live_quests FAIL (11 checks, 1 failed)
```

**test_sk_acts** @ e7710a3f (rc=1, 235 s)
```
FAIL ACT1 planted fault: without the perks the shove, the steal key, the cast key without a staff, the forge's card and the wall are as they always were  [bout true bare true shove {  } steal { "open": true, "tried": 1, "why": [""], "odds": 0.62324756675962 } blade true tide true will 74.0 -> 74.0 forge true ["make", "buy", "order:open", "mend:open", "works_tool", "mode:standard", "mode:deep", "leave"] wall 0.00]
FAIL ACT7 forward and the jump key at a 1.4 m wall: he is on top of it (at its foot before)  [0.00 m from the top, before 0.00; pulled up 0]
```

**test_take_over_anyone** @ e7710a3f (rc=1, 299 s)
```
CHECK FAIL TA01 the pages hold the whole town once and go round; looking changes nothing [1223, 14, 1209, 24, 1200]
TEST take_over_anyone FAIL (13 checks, 1 failed)
```

**test_wild_scenic_stand** @ e7710a3f (rc=1, 1616 s)
```
FAIL ST3 tuning_field in the saddle  [up true, rode to 1.5 m, down false, '[@interact] Tap the first of the spires']
FAIL ST3 hour_graves in the saddle  [up true, rode to 1.4 m, down false, '[@interact] Stand where the shadow lies']
FAIL ST3 scarecrow_wedding in the saddle  [up true, rode to 1.3 m, down false, '[@interact] Dismount at the scarecrows' wedding']
FAIL ST4 scarecrow_wedding by night  [23:00, 2.9 m short, '[@interact] Rein in at the scarecrows' wedding', 0 lights]
FAIL ST2 hay_cathedral on foot by day  [seen from 45 m true, 3.0 m short, '[@interact] Rein in at the last haystack' | You do it rather well. One hat falls off, at the right moment. (Fair meeting: keepers ask you a little less today.)]
FAIL ST3 hay_cathedral in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 hay_cathedral after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2002, \"clear_head\": 1998, \"downs_claim\": 1999, \"fair_meeting\": 2005, \"fey_luck\": 1998, \"glass_chime\": 2001, \"light_feet\": 1996, \"patience\": 2003, \"quiet_dead\": 2003, \"safe_passage\": 2004, \"small_wish\": 1999, \"storm_sense\": 2005, \"warm_bones\": 2001 }", "used": "[\"sc:acorn_bank|deposit\", \"sc:answering_hollow|call\", \"sc:bell_field|ring
PASS ST6 no SCRIPT ERROR; never through the floor  [0 [] falls 0]
```
