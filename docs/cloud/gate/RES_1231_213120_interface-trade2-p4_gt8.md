# Result 1231_213120_interface-trade2-p4_gt8 (FINAL, 23:29 UTC, by GT8)
- branch: claude/prod-interface-p4@2aac040f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_a_fight_won | no verdict (killed) | 143 | 969 | 1 | 0 |
| test_boss_encounters_integrated | PASS | 0 | 71 | 0 | 0 |
| test_db_bosses_unit | PASS | 0 | 57 | 0 | 0 |
| test_told_spell_keys | PASS | 0 | 220 | 0 | 0 |
| test_trade_window | PASS | 0 | 57 | 0 | 0 |

**test_a_fight_won** (rc=143, 969 s)
```
SCRIPT ERROR: Invalid call. Nonexistent function 'record_slay' in base 'Nil'.
(tail)
CHECK ok   FW2 no handle, no name in brackets Beornoth Under-Lord fell at the Hollowbone Barrow, by the hand of Wynn Ashby. Wynn Ashby carries the Wightbreaker Grave-Censer Blade of the Hollowbone Barrow now. Beornoth Under-Lord had it before.
CHECK ok   FW1 he is dead and his sword is taken [{ "ok": true, "boss_id": 1456227214134229229 }, { "ok": true, "boss_id": 1456227214134229229, "player_slot": 0, "relic_item_id": 4611686018435687253, "relic": { "relic_item_id": 4611686018435687253, "boss_id": 1456227214134229229, "relic_name": "Wigh
CHECK ok   FW3 a boss only the simulation knows is told on the screen 2
SCRIPT ERROR: Invalid call. Nonexistent function 'record_slay' in base 'Nil'.
          at: _initialize (res://tests/ui/test_a_fight_won.gd:46)
          GDScript backtrace (most recent call first):
              [0] _initialize (res://tests/ui/test_a_fight_won.gd:46)
Terminated
```

**test_boss_encounters_integrated** (rc=0, 71 s)
```
=== BOSS ENCOUNTERS GATE SUMMARY: 25 passed, 0 failed (27598 ms) -> PASS ===
```

**test_db_bosses_unit** (rc=0, 57 s)
```
SUMMARY: 42/42 PASS, 0 FAIL
```

**test_told_spell_keys** (rc=0, 220 s)
```
```

**test_trade_window** (rc=0, 57 s)
```
```

**Taken by GT8, 21:32 UTC: test_trade_window, test_a_fight_won, test_boss_encounters_integrated, test_told_spell_keys, test_db_bosses_unit.** What is not named here is free.

**test_a_fight_won breaks off on 2aac040f in the middle of its rows: `Nonexistent function 'record_slay' in base 'Nil'`, test_a_fight_won.gd:46.** FW1, FW2 and FW3 had passed before it; FW4 and what stands after line 46 were not reached. By reading: `GearMaker.make(data, "wpn.arming_sword", ...)` two lines above gave nothing back (its `CraftingData.new()` is not loaded in the test, perhaps). The process does not end after it; I stopped it after 16 minutes (rc 143).

