# Result 0102_idle_sk-after-sweep6_gt8 (part, 64 to come, 12:20 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_any_sword | PASS | 0 | 289 | 0 | 1 |
| test_arms_worn | PASS | 0 | 51 | 0 | 0 |
| test_bed_at_the_bar | PASS | 0 | 150 | 0 | 0 |
| test_big_foe_camera | PASS | 0 | 65 | 0 | 0 |
| test_carters | **FAIL** | 1 | 220 | 0 | 0 |
| test_crag_camp | PASS | 0 | 179 | 0 | 1 |

**test_any_sword** (rc=0, 289 s)
```
CHECK ok   AS10 0 SCRIPT ERROR []
```

**test_arms_worn** (rc=0, 51 s)
```
```

**test_bed_at_the_bar** (rc=0, 150 s)
```
BED AT THE BAR: 5/5 passed
```

**test_big_foe_camera** (rc=0, 65 s)
```
```

**test_carters** (rc=1, 220 s)
```
FAIL CA7 somebody of the town brings him the word -- 
CARTERS: 7/8 passed
(tail)
PASS CA2 what is handed out in talk can be done too -- An answer has come from the capital
PASS CA3 by the key at the granary it goes on a cart that is on the road; it is not there yet -- [["deliver", "send:216172782113783818", "burn"], { "id": 1, "slot": 0, "sid": 216172782113783818, "name": "Halidor", "sent": 14, "left": 14, "sent_at": 2876580, "due": 2877360, "carrier": 4688768, "carte
PASS CA5 saved and loaded on the way; the cart's own card names the load -- ["Your grain | 14 measures for Halidor |  |  | Hear their news", [{ "attack": "", "attack_at": -1, "carrier": 4688768, "carter": "Runa Dray", "due": 2877360, "id": 1, "left": 14, "name": "Halidor", "road": "north quarry", "s
PASS CA6 two raiders step out at the cart he stands by; beaten off, nothing is lost -- [4688768, ["carters_1_0", "carters_1_1"], 2, { "attack": "held", "attack_at": 2876580, "carrier": 4688768, "carter": "Runa Dray", "due": 2877360, "id": 1, "left": 14, "name": "Halidor", "road": "north quarry", "se
PASS CA4 its hours over it is in THAT town; the board says so and the journal closes the errand -- [2091, 8034, 295820, 287740, [{ "quest_id": "carters:1", "kind": "carters", "source": "carters", "title": "Grain for Halidor", "text": "14 measures of grain came to Halidor by cart from Belorgard. The 
FAIL CA7 somebody of the town brings him the word -- 
PASS CA8 where nobody wants for grain nobody takes it; and his own hand counts for more than walking beside it, and that for more than sending it -- 
CARTERS: 7/8 passed
```

**test_crag_camp** (rc=0, 179 s)
```
PASS CC8 no SCRIPT ERROR  [0 []]
test_crag_camp: 9/9 passed
```

**Taken by GT8, 11:58 UTC: test_any_sword, test_arms_worn, test_bed_at_the_bar, test_big_foe_camera, test_carters, test_crag_camp, test_db_judge, test_db_mouths, test_door_parking, test_envoys, test_errands, test_errands_by_screen, test_evening_by_mouse, test_every_aim_has_a_place, test_first_descent, test_first_page, test_foe_ford, test_followups, test_gear_through_play, test_grain_carts, test_grammar_fixes, test_hamlet_book, test_hand_grip, test_hud_layout, test_hurt_on_the_way, test_inn_town, test_item_loop, test_killing_in_the_hall, test_launcher, test_life_home_country, test_life_inheritance, test_lord_roofs, test_m_realm_watch, test_monster_forms, test_mouse_business, test_near_things, test_old_lairs, test_orientation_line, test_own_past, test_person_foe, test_place_moments, test_place_word, test_player_words, test_pleas_play, test_prop_solids, test_quests_integrated, test_road_killed_country, test_sk_magic_soaked, test_sk_perks_felt, test_sk_teachers_live, test_spear_stands, test_story_ends_by_keys, test_story_engine, test_take_over_anyone, test_takeover_anyone, test_talk_face, test_ten_screens_host, test_tight_camera, test_town_home_walls, test_town_talk, test_ui_strings, test_viewmodel_coverage, test_war_small_matter, test_we_open_sky_journey, test_we_way_meets_e2e, test_weapon_fit, test_wild_arts, test_worn_tools, test_yard_lessons_near, test_your_place.** What is not named here is free.

The sixth part of GT8's idle work on SK's join 070e4a28, behind every request: the suites of CI's list that no page of this join named at 12:10 UTC on 2 January (looked up on the live pages, GT6's sweep among them).

**Reds, one by one:**

