# Result 1223_050244_standstill2 (final)
- branch: claude/fix-barrow-stalemates @ c075b919; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 5 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 2 runs, 244 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_barrow_end | PASS | 114 | 2.7 |  |
| test_barrow_no_standstill | PASS | 74 | 2.4 |  |
| test_combat_rules | PASS | 4 | 0.2 |  |
| test_foes_come | PASS | 377 | 2.7 |  |
| test_rig | PASS | 24 | 0.3 |  |
