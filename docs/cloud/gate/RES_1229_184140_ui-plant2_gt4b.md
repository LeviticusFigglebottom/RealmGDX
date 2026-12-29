# Result 1229_184140_ui-plant2_gt4b (part, 19:23 UTC, 2 to come)
- branch: claude/prod-ui-r29-plant; run on d8c71fa4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_vault_hero bites on its plant** (dungeon.gd: the shut-off of the hero's keys under a menu taken out): the rows below; the other rows are green.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_vault_hero | - | RED (exit 1) | 101 | 4.8 | 0 | - | d8c71fa4 |

test_vault_hero, the failing lines:
```
  [FAIL][keys_shown] the pause menu is shown, the hero hears the keys
  [FAIL][keys_shown] the pause menu is shown, the hero hears the keys
```

To come: test_keys_photo, test_card_keeps_keys
