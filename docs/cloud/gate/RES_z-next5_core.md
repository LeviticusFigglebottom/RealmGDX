# RES z-next5_core
- **in work, 554 to go**, GT7, 2026-12-24 02:06 UTC. claude/cloud-z-next5, begun on e8bf19df0, since 01:02 UTC on **09fcc1d0a** (Z, 01:05 UTC); every row says its commit. First the rows STATUS_Z names as not run yet, with the sieges and wars, then the rest of the core profile; last the rows Z has green already. **Left out, Z runs them:** region_sweep, out_of_the_water, shut_leaf, home_land, we_ice_e2e, we_roads_e2e, fix_companions, foes_come, every_foe_hurts, w_travel_live, z_first_hour, first_evening, rumours_journey, crime_seen, fix_crime. test_valley_mounts PERF runs again alone, three a side in turn.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **18 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 15 suites.

**For Z: `test_z_audit2` is new on next5** (green on the trunk 5db69a54a).
- ZB1, twice: U's bridge warden stands before the traveller at the waystone ("pay, refuse, leave"), the same as in `test_w_travel_live`: the test must answer him, as `test_we_ice_e2e` does with `_pay_warden`.
- ZA1: 2 of 5 stalls kept at 15:00 (3 wanted; 4 on the trunk). It runs once more alone, to tell a slow start from a fault.
- `test_first_ten_minutes` and `test_siege_host` were killed for memory the first time and are green alone.

## Red
- `test_valley_mounts` [e8bf19df] rc 1, 243 s, 0 SCRIPT ERROR, peak 3956 MB, 2 beside at start
    - [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 104.3 us, idle 5.1 us, live average 135.2 us
    - claude/one 5db69a54a (the trunk it stands on): green 209 s
- `test_z_audit2` [09fcc1d0] rc 1, 451 s, 0 SCRIPT ERROR, peak 4804 MB, 0 beside at start
    - FAIL ZA1 the journey begins at 15:00, the stalls kept, the court sitting  [15:00, 2 of 5 stalls, court '']
    - FAIL ZB1 the waystone offers no trip and says why  [{ "title": "Bridge-warden Edwin", "body": "\"Hold there.\" Bridge-warden Edwin stands in your way. \"By the Bridge Penny of the Empire of Osuric, 4 copper to cross. Hard: Fulk says a road is not a gift. Do you pay?\"", "notice": ": ", "choices": [{ "id": "pay", "text": "Pay 4 copper", "on": true, "hint": "Your purse holds 225 copper" }, { "id": "refuse", "text": "Re
    - FAIL ZB1 reading it gives one short line, no list of names  ['' | '"Hold there." Bridge-warden Edwin stands in your way. "By the Bridge Penny of the Empire of Osuric, 4 copper to cross. Hard: Fulk says a road is not a gift. Do you pay?"']
    - claude/one 5db69a54a (the trunk it stands on): green 233 s
- `test_war_campaign_journey` [09fcc1d0] rc 124 (guard: cut for time), 1801 s, 0 SCRIPT ERROR, peak 3924 MB, 1 beside at start
    - no FAIL line; last lines:
    -   the inn did not ask: player (-23.0, 3.000195, -16.8125), door (-23.0, 3.0625, -18.8125), open: is_dialogue_open, battle false
    -   STILL OPEN after four cancels: is_dialogue_open; card [] 
    -   STILL OPEN after four cancels: is_dialogue_open; card [] 
    -   STILL OPEN after four cancels: is_dialogue_open; card [] 
    -   STILL OPEN after four cancels: is_dialogue_open; card [] 
    -   STILL OPEN after four cancels: is_dialogue_open; card [] 
    - claude/one 5db69a54a (the trunk it stands on): still to run

## Green on e8bf19df (seconds)
test_every_script_loads 106, test_z_opening_hour 32, test_w_feared_roads 32, test_war_march 327, test_life_law 476, test_z_belorgard_fit 890, test_first_ten_minutes 398, test_first_evening 263, test_orientation_live 271

## Green on 09fcc1d0 (seconds)
test_siege_host 332, test_siege_town 684, test_siege_journey 954, test_war_people 28, test_war_prices 4, test_war_lose 283, test_war_recall 221, test_war_stay 353, test_war_walls 472
