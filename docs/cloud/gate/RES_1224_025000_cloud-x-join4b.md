# Result 1224_025000_cloud-x-join4b (part, 15 to come, by GT6)
- branch: claude/cloud-x-join4 @ 6062716f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 pass, 0 red, 15 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 9

1 name(s) not on the branch, not run.

Taken by GT6, 24 December 02:46 UTC.
Names that are not on the commit, and what runs in their place: test_db_delve_bots -> test_db_bots; test_we_weather -> test_we_fire_weather and test_weather_acts; test_fight_prompts has nothing like it here (it lives on the PC's ui branches).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_ten_minutes | 6062716f | pass | 449 | 5.3 | 0 |
| test_z_one_teacher | 6062716f | pass | 124 | 4.9 | 0 |
| test_z_belorgard_fit | 6062716f | pass | 881 | 3.7 | 0 |
| test_n_weave_e2e | 6062716f | pass | 329 | 4.4 | 0 |
| test_db_delve_bots | 6062716f | **NOT RUN** | 0 |  | 0 |
| test_barrow_mouth | 6062716f | pass | 251 | 4.2 | 0 |
| test_town_reasons | 6062716f | pass | 191 | 2.5 | 0 |
| test_rumours_journey | 6062716f | pass | 249 | 3.9 | 0 |
| test_life_factions | 6062716f | pass | 1149 | 3.9 | 0 |

**test_db_delve_bots** @ 6062716f (rc=-2, 0 s)
```
no such suite on this commit
```

---

## Carried on by the new GT6 session, 2026-12-24 17:10 UTC
- branch: claude/cloud-x-join4 @ 6062716f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **11 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 12

Suites that had no result when the usage limit struck run again here. The branch's newest commit 9e825366 changes one page of docs only, so 6062716f stands for it. test_fight_prompts is not on this branch.

**test_settlement_actors:** not X's. The game's own row holds (seed 4: 0 legs astray); red is the test's planted fault, which finds nothing on that seed. The same row was red on 23 December on batches 2, 4 and 5 (GT5). The test wants another seed.

**test_z_audit2, three rows:** ZA1, at 15:00 only 2 of 5 stalls are kept and no court sits; ZB1 twice, at the waystone the bridge-warden's toll card ("Hold there", 4 copper) stands up in place of the stone's own words. **Not X's, and known:** GT7 found the same three on next5 09fcc1d0 (24 Dec 01:39 UTC). The causes are with Z: three of the five keepers are on the levy in this world, and the bridge's warden asks first; the tests are mended on next5, the levy's rule goes into next6 (INBOX_Z). test_life_skills, test_life_companions, test_foes_come, test_vault_journey and test_first_evening are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_sk_magic_law | 6062716f | pass | 452 | 4.4 | 0 |
| test_orientation_live | 6062716f | pass | 380 | 5.1 | 0 |
| test_vault_journey | 6062716f | pass | 430 | 5.2 | 0 |
| test_foes_come | 6062716f | pass | 386 | 3.8 | 0 |
| test_life_companions | 6062716f | pass | 317 | 4.1 | 0 |
| test_life_skills | 6062716f | pass | 291 | 3.9 | 0 |
| test_first_evening | 6062716f | pass | 317 | 4.3 | 0 |
| test_we_fire_weather | 6062716f | pass | 117 | 2.9 | 0 |
| test_weather_acts | 6062716f | pass | 40 | 2.5 | 0 |
| test_town_trade_rooms | 6062716f | pass | 312 | 3.7 | 0 |
| test_z_audit2 | 6062716f | **FAIL** rc=1 | 469 | 4.9 | 0 |
| test_settlement_actors | 6062716f | **FAIL** rc=1 | 84 | 2.8 | 0 |
| test_db_bots | 6062716f | pass | 1025 | 3.6 | 0 |

**test_z_audit2** @ 6062716f (rc=1, 469 s)
```
FAIL ZA1 the journey begins at 15:00, the stalls kept, the court sitting  [15:00, 2 of 5 stalls, court '']
FAIL ZB1 the waystone offers no trip and says why  [{ "title": "Bridge-warden Edwin", "body": "\"Hold there.\" Bridge-warden Edwin stands in your way. \"By the Bridge Penny of the Empire of Osuric, 4 copper to cross. Hard: Fulk says a road is not a gift. Do you pay?\"", "notice": ": ", "choices": [{ "id": "pay", "text": "Pay 4 copper", "on": true, "hint": "Your purse holds 225 copper" }, { "id": "refuse", "text": "Refuse", "on": true, "hint": "4 copper goes on the roll, and the Empire of Osuric remembers it" }, { "id": "leave", "text": "Say nothing", "on": true, "hint": "Turn round and nothing
FAIL ZB1 reading it gives one short line, no list of names  ['' | '"Hold there." Bridge-warden Edwin stands in your way. "By the Bridge Penny of the Empire of Osuric, 4 copper to cross. Hard: Fulk says a road is not a gift. Do you pay?"']
```

**test_settlement_actors** @ 6062716f (rc=1, 84 s)
```
FAIL seed 4: every leg of a walk follows a street or a link (0 astray); without links 0 are found astray
FAILED (1)
SUMMARY 37/38
```
