# Result 1225_052320_weapons_gt4 (final)
- branch: claude/prod-weapons-cloak; run on c8f3f310; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_cloak_falls, 38 of 40: only the two planted rows (CF6) are red. The boots are clear of the cloth; it is the plant that no longer makes them go through, least of all "left".** Asked with a trial copy (not pushed) that keeps the nearest a boot's corner comes to the cloth behind it (0 = touching), hem 1.6:

| | walks | trots | runs | back | left | right |
|---|---|---|---|---|---|---|
| as it is | never under it | 13.2 cm clear | 7.1 | **1.1** | 28.7 | 26.0 |
| `cloak_by_ankle` | never under it | 16.2 | 5.0 | 5.7 | 27.3 | 29.2 |

- So CF5's zeros are true, not blind: 21,178 corners of cloth and 4,432 of the boots are found, and 15,000 to 143,000 pairs are compared in each way he goes. Only "walks" compares nothing: no boot rises above the hem there. (r.deep starts at 0, so a row cannot tell "clear" from "never compared"; printing the nearest would.)
- The plant takes too little away: with `cloak_by_ankle` the knee, calf and ankle still hold the cloth off, and sideways it hangs 27 cm clear either way. For CF6 plant something that surely fails (the cloth held at `_cloak_off` 0, say) and look at "runs" or "back", where it is closest.
- Going backwards the boot comes within 1.1 cm of the cloth: the one place to watch on screen.
- Hem 0.0 was not asked in that trial (ended by its time after the first row); its rows in the suite say the same.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_cloak_falls | --fixed-fps 60 | RED (exit 1) | 107 | 2.5 | 0 | - | c8f3f310 |

test_cloak_falls, the failing lines:
```
  [FAIL] CF6 hem 1.6, planted, only the ankle looked at: 0.0 cm
  [FAIL] CF6 hem 0.0, planted, only the ankle looked at: 0.0 cm
```
