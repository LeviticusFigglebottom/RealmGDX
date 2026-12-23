# Result 1223_155503_look-trunk-b (final, 16:04 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-23 15:59 UTC
- branch: claude/cloud-ct-civic @ 818bd4e4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_l10n_string_table | PASS | 1 | 0.0 | 0 | 2 |
| test_m_deeds_live | **red** (exit 1) | 82 | 3.3 | 0 | 2 |

### test_m_deeds_live: failing lines
```
CHECK FAIL WORLDLINE (F8): the arson with the price before, after and today Nothing you have done has reached beyond its moment yet. The valley's story is still its own.
CHECK FAIL WORLDLINE (F8): the arson links to the shortage and the map's badges 
TEST m_deeds_live FAIL (28 checks, 2 failed)
```

## Notes
- **test_m_deeds_live is red on the trunk itself (818bd4e4)**, in the same two WORLDLINE (F8) rows as in RES_1223_152642_look-map and on its base there: the arson is neither on the page nor among the map's badges. So the look branches did not bring it. test_l10n_string_table green.
