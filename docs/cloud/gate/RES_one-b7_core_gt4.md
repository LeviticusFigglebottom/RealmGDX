# Result one-b7_core_gt4 (part, 05:06 UTC, 29 to come)
- branch: claude/pc-country-b7; run on b9474058; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 3 not green; SCRIPT ERROR 0

Nobody asked: this fills the gaps between requests, beside GT7's `RES_one-b7_core`, from the bottom of the core list: suites whose own file changed since their last green row (seen.py). Requests go first.

**test_n_band_e2e, 29 of 30: two dens of the country stand where no ground was kept for them (`country_elk_shallows`, `country_bear_scree`).** On d7bfed25 it was 33 places, because the row did not know the country's own yet; Y's 8d8dc38e then taught it to ask the woods' circles, and these two are what is left. From the code, not traced: the ground is kept (`ValleyPlaces.hold_country`) for the dens as they would lie if no beast had its lair yet (`_country_places`, bare terrain), but the dens themselves are planned afterwards on a terrain that knows the lairs (`_plan_country`: `wcn.plan(seed, t, …)`, `lair_clear_m`), and a den near a lair moves. No tree is within 8 m of any of them, so the row beside is green. For Y: plan both with the same terrain, or keep the ground again for a den that moved.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_n_upland_unit | - | PASS | 91 | 2.9 | 0 | - | b9474058 |
| test_n_bread_eases_e2e | --fixed-fps 60 | RED (exit 2) | 217 | 4.2 | 0 | 1414 | b9474058 |
| test_n_band_e2e | - | RED (exit 1) | 397 | 4.2 | 0 | 1414 | b9474058 |
| t_bread_card (GT4 trial: the bread test printing the card) | --fixed-fps 60 | RED (exit 2) | 184 | 4.3 | 0 | 1414 | b9474058 |

test_n_bread_eases_e2e, the failing lines:
```
  [FAIL] BE03 :: while it is dear and falls the keeper has a word for it -- on 0 of 5 such days
  [FAIL] BE07 :: whenever a ruler's grain is on the road the keeper tells of it -- 9 days with a cart on the road
```

test_n_band_e2e, the failing lines:
```
  [FAIL] PLACES :: every place, nest and ground stands where the world cleared for it (18) -- not cleared: ["country_elk_shallows", "country_bear_scree"]
```

t_bread_card (GT4 trial: the bread test printing the card), the failing lines:
```
  [FAIL] BE03 :: while it is dear and falls the keeper has a word for it -- on 0 of 4 such days
  [FAIL] BE07 :: whenever a ruler's grain is on the road the keeper tells of it -- 8 days with a cart on the road
```

t_bread_card (GT4 trial: the bread test printing the card), the lines asked for:
```
    TRIAL manner='' card: Wendel's Stall The market square  Old Wendel Marsh is busy with another customer. Coin and wares sit within easy reach. / Deals in grain, timber, stone. Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   8 coppers a measure; 20 left today. 212 left on the stall. Your purse holds 150 coppers. 71 left on the stall. Your purse holds 150 coppers. Once a day: prices down, 
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. Coin or fear may keep a mouth shut. An honest one goes to the watch. 
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. The rain keeps eyes down: nobody sees far in it. Coin or fear may keep a mouth shut. An honest one g
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. Coin or fear may keep a mouth shut. An honest one goes to the watch. 
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. Coin or fear may keep a mouth shut. An honest one goes to the watch. 
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. Coin or fear may keep a mouth shut. An honest one goes to the watch. 
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. The fog is thick: nobody sees far in it. Coin or fear may keep a mouth shut. An honest one goes to t
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. Coin or fear may keep a mouth shut. An honest one goes to the watch. 
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. Coin or fear may keep a mouth shut. An honest one goes to the watch. 
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. Coin or fear may keep a mouth shut. An honest one goes to the watch. 
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. The fog is thick: nobody sees far in it. Coin or fear may keep a mouth shut. An honest one goes to t
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. Coin or fear may keep a mouth shut. An honest one goes to the watch. 
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. Coin or fear may keep a mouth shut. An honest one goes to the watch. 
    TRIAL manner='refuse' card: Wendel's Stall The market square  Wendel puts both hands flat on the wares. "Not while the watch is asking for you. Answer for it at the assize, and then come back." Your purse 150 coppers Stall purse 1000 coppers The Weavers' Circle Goods cost 6 in the hundred more   Theft is a deed. Eyes in the square may be on you. The rain keeps eyes down: nobody sees far in it. Coin or fear may keep a mouth shut. An honest one g
```

To come: test_n_week_e2e, test_n_rv_plots_e2e, test_n_weave_e2e, test_n_family_e2e, test_n_family_unit, test_n_home_e2e, test_n_hunt_e2e, test_n_copper_ahead, test_n_land_unit, test_m12_structure_registry_planner_coverage, test_db_loot_reach, test_db_boss_duels, test_valley_site_dungeon_mount, test_settlement_people, test_region_plan, test_vault_way_up, test_hamlet_people_names, test_prop_collision, test_ws9_census_valley, test_z_stations_purse, test_z_audit2, test_map_truth, test_z_e_rule, test_map_stall, test_story_play_wild, test_story_play_guilds, test_story_play_faith, test_story_play_crown, test_story_bots
