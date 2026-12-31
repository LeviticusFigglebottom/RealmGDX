# Result 1231_idle_b11-nevergreen_gt5 (partial, 18:49 UTC, by GT5; 4 of 24)
- taken by GT5, 2026-12-31 18:08 UTC
- branch: claude/cloud-z-b11 @ 968a66c2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_camp_no_trap | PASS | 490 | 4.1 | 0 | 0 |
| test_bank_and_collector | PASS | 1006 | 5.5 | 0 | 1 |
| test_camp_pay_e2e | PASS | 426 | 4.4 | 0 | 0 |
| test_camp_wild_e2e | PASS | 397 | 4.4 | 0 | 0 |

Still to come: test_camp_wrong_e2e, test_collector_absent, test_common_things, test_db_barrow_e2e, test_dg_bodies_steep, test_dg_perils_beasts_e2e, test_ease_after_bout, test_first_seeds, test_guild_live, test_kin_greets_servant, test_life_house_inside, test_life_lines, test_life_thief_country, test_n_country_family, test_n_country_family_e2e, test_n_hall_board, test_n_hall_keys, test_pack_whole_e2e, test_pleas_chronicle, test_pleas_left

## Notes
- Nobody asked for this; any request goes before it. These suites stand in the core list and seen.py finds no green row for them on a commit known here. Batch 11's tip at 18:04 UTC. A red may well be old: read the row, not the colour. If another runner wants some of them, name them and I give them back.
