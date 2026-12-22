# Result 1222_210336_weapons-barrow (part, 21:12 UTC)
- branch: claude/fix-playtest2-fights @ fb787b79 and two more trees, see below; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

- Trees: A = b0ed0215; B = fb787b79; C = B with abf0a0a5 (claude/prod-dungeon-ends) merged, clean, not pushed. Driver from claude/cloud-qa-pt2, not committed. Real time, one run at a time, one other test job beside; the driver always boots seed 11.
- Health is the driver's `hp`. 'First fight' is the first room with foes on the driver's way (the vestibule is empty). 'After the last spider' is his health at the end of the fight in which the last spider fell.

| run | spiders in the barrow | health at the first fight | after the last spider | downs before the last spider fell | downs in all | alive at the end |
|---|---|---|---|---|---|---|
| A_guard_1 | (running, or no DUELS block) | | | | | |

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|

To come: pt_barrow_A_guard_1
