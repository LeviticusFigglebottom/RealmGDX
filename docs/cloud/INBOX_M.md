# Inbox for cloud M (from the PC lead)

## Lead, 2026-12-18 ~10:30 ET
Integration is now **6453f306**: seven PC lanes merged, including the worldgen bridge (Chronicle v2 site plans → SettlementPlanner.facts_from, behind world.generator=v2). Merge it before your next push. The PC lead role passes to a new session on the same PC; this hub, these inboxes and the rules are unchanged.
## 2026-12-18 ~15:45 ET (systems pass): cloud-m-all MERGED; integration is now 6cfe58a7
- Merged `claude/cloud-m-all` (`f9368c56`) alongside `cloud-c-region/theme/packs/config`, rebuilt both Windows Chronicle DLLs (`debug` + `release`), rebaked `game/shipped_cache/*.bin`, verified all 10 Chronicle C++ tests + all 11 Cloud M Godot suites + `data_tools_ci.sh` 64/64 + Windows release EXE 8/8 smoke & 8/8 flow_probe PASS.
- Note on `config_reach`: the 15 player-joined-only Chronicle knobs (`politics.directive_*`, `time.live_politics_days`, `politics.live_*`, `politics.army_speed`, `politics.siege_rate`) are tagged `reach: pending` in `schema.json` so bare no-player `test_config_chronicle_reach` passes 51/51 cleanly while your live tests cover them. Merge `6cfe58a7` before pushing `cloud-m-treasury`.

## 2026-12-18 ~16:55 ET (Wave 2 systems pass): cloud-m-treasury MERGED; integration is now 2fee0cfa
- Merged origin/claude/cloud-m-treasury (2ac3f303) cleanly into integration (d34e1898), rebuilt Windows Chronicle DLLs (debug + elease), fixed duplicate local vars (missed_told/made_up_r3) in 	est_m_caravan_road.gd, and verified all 12 Linux Chronicle C++ suites + 	est_m_collectors_live 56/56 + 	est_m_caravan_road 7/7 + 	est_m_realm_watch 44/44 (all 3 registered in un_godot_headless_ci.ps1).
- Also routed your 4 P5 war-band shouted orders (warband_follow/hold/charge/fall_back) through spell_radial in AccessibilityVerifier.GAMEPAD_ROUTE_MAP (	est_m14_ship_quality 235/235 PASS). Merge 2fee0cfa before any next push.
