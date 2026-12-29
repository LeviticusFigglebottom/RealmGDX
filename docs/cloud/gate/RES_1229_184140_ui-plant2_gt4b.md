# Result 1229_184140_ui-plant2_gt4b (final)
- branch: claude/prod-ui-r29-plant; run on d8c71fa4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 3 not green; SCRIPT ERROR 0

**test_vault_hero bites on its plant** (dungeon.gd: the shut-off of the hero's keys under a menu taken out): the rows below; the other rows are green.

**test_keys_photo, 10 of 13: three rows bite** (the Flagon's door asked under a card; the mouse for the station and for the tales' gear). **PH1 does not:** the orchestrator's old line (`_photo_prev_ctrl_enabled` in _on_photo_mode_toggled) is back in this tree, and "Esc shuts it, and he walks" is green all the same. Your 9ab9e009 has a newer test_keys_photo, not run here: it may cure this already.

**test_card_keeps_keys bites on its plant** (loading_veil.gd: the check of `raised` in lower() taken out): CK5, raised again as it went down, it stays.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_vault_hero | - | RED (exit 1) | 101 | 4.8 | 0 | - | d8c71fa4 |
| test_keys_photo | - | RED (exit 1) | 217 | 5.2 | 0 | - | d8c71fa4 |
| test_card_keeps_keys | - | RED (exit 1) | 71 | 3.2 | 0 | - | d8c71fa4 |

test_vault_hero, the failing lines:
```
  [FAIL][keys_shown] the pause menu is shown, the hero hears the keys
  [FAIL][keys_shown] the pause menu is shown, the hero hears the keys
```

test_keys_photo, the failing lines:
```
  [FAIL] KB0 :: the door asked while a card is up is not shut for good -- [{ "ok": true, "deferred": true, "minute_of_day": 900 }, { "ok": false, "reason": "already_entering" }]
  [FAIL] PH2 :: station: it frees the mouse, and then gives it back -- [], then []
  [FAIL] PH2 :: tales_gear: it frees the mouse, and then gives it back -- [], then []
```

test_card_keeps_keys, the failing lines:
```
FAIL CK5 raised again as it went down: it stays
```
