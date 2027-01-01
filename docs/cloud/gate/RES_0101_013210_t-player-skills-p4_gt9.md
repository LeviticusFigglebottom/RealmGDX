# Result 0101_013210_t-player-skills-p4_gt9 (part, 11 to come, by GT9)
- branch: claude/cloud-t-as-player-p4 @ 3260f088; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 11 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 02:05 UTC: test_life_permadeath, test_n_battle_rest_e2e, test_n_fix_barrel_dog, test_n_week_e2e, test_sk_acts, test_sk_finesse, test_sk_grit, test_sk_might, test_sk_presence, test_sk_reach_player, test_sk_wits.** What is not named here is free.

A red suite runs once more with REALM_TEST_AS_BEFORE=1; its row carries that name.

**test_n_battle_rest_e2e, BR01 and BR04:** the suite asks for the old bed: E at the Flagon is to open the card with "sleep" on it. In the new hall E opens no card (E []), the bed is asked of Marta. BR04 stands on the same card.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_battle_rest_e2e | 3260f088 | **FAIL** rc=2 | 173 | 4.8 | 0 |

**test_n_battle_rest_e2e** @ 3260f088 (rc=2, 173 s)
```
  [FAIL] BR01 :: in peace N opens the wait card and E at the Flagon offers a room -- N ["wait_hour", "wait_dusk", "leave"], E [], 15:32
  [FAIL] BR04 :: the card that stood open sells neither its hour nor its night -- opened true, hour: '', night: { "ok": false, "error": "not_night" }, clock +0, purse 130 -> 130
```
