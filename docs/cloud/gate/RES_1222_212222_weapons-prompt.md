# Result 1222_212222_weapons-prompt (part, 21:30 UTC)
- branch: claude/fix-playtest2-fights @ bc192bdf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_bout_and_guard | PASS | 106 | 2.5 |  |

To come: test_hud_layout, test_orientation_live, test_valley_interact_pick, test_valley_mounts, test_valley_spell_hud
