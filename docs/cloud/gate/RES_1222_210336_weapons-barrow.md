# Result 1222_210336_weapons-barrow (part, 21:17 UTC)
- branch: claude/fix-playtest2-fights @ fb787b79 and two more trees, see below; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- Trees: A = b0ed0215; B = fb787b79; C = B with abf0a0a5 (claude/prod-dungeon-ends) merged, clean, not pushed. Driver from claude/cloud-qa-pt2, not committed. Real time, one run at a time, one other test job beside; the driver always boots seed 11.
- Health is the driver's `hp`. 'First fight' is the first room with foes on the driver's way (the vestibule is empty). 'After the last spider' is his health at the end of the fight in which the last spider fell.

| run | spiders in the barrow | health at the first fight | after the last spider | downs before the last spider fell | downs in all | alive at the end |
|---|---|---|---|---|---|---|
| A_guard_1 | 2 | 64 | 27 | 4 | 5 | 0 of 7 |
| B_guard_1 | (running, or no DUELS block) | | | | | |

A_guard_1:
```
guard 7 | 8 s | hp 64 -> 0 DOWN | swings 7, hits 4, foe hp -102, kills 0 | tells 7, hurt 9 | guards 4 dodges 0 | staggered 0 | met { "?": 5 }
guard 7 | 7 s | hp 38 -> 0 DOWN | swings 3, hits 2, foe hp -54, kills 0 | tells 8, hurt 7 | guards 5 dodges 0 | staggered 0 | met { "?": 5 }
guard 7 | 16 s | hp 38 -> 27 | swings 19, hits 2, foe hp -54, kills 3 | tells 10, hurt 3 | guards 7 dodges 0 | staggered 0 | met { "?": 2 }
guard 4 | 7 s | hp 27 -> 22 | swings 5, hits 2, foe hp -54, kills 1 | tells 3, hurt 1 | guards 3 dodges 0 | staggered 0 | met { "?": 2 }
guard 3 | 7 s | hp 22 -> 18 | swings 5, hits 2, foe hp -54, kills 1 | tells 3, hurt 1 | guards 3 dodges 0 | staggered 0 | met { "?": 2 }
guard 2 | 4 s | hp 18 -> 0 DOWN | swings 3, hits 2, foe hp -37, kills 0 | tells 2, hurt 1 | guards 2 dodges 0 | staggered 0 | met { "?": 2 }
guard 2 | 6 s | hp 40 -> 15 | swings 9, hits 4, foe hp -72, kills 2 | tells 5, hurt 3 | guards 4 dodges 0 | staggered 0 | met { "?": 4 }
alive 0 of 7, downs 5, prompts {  }, 142 s below
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| pt_barrow_A_guard_1 | PASS | 214 | 2.5 |  |

To come: pt_barrow_B_guard_1
