# Result 1222_210336_weapons-barrow (part, 22:07 UTC)
- branch: claude/fix-playtest2-fights @ fb787b79 and two more trees, see below; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 12 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 12 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- Trees: A = b0ed0215; B = fb787b79; C = B with abf0a0a5 (claude/prod-dungeon-ends) merged, clean, not pushed. Driver from claude/cloud-qa-pt2, not committed. Real time, one run at a time, one other test job beside; the driver always boots seed 11.
- The barrow is always the game's own `dungeon_portal` in Belorgard (Hollowbone Barrow, seed 11): **it has two giant spiders** (barrow_giant_spider_3 and _4, 90 hp each, lurking), so this is the case of two. The vestibule is empty; the first room is the study (room_3), where the first spider drops on him. The driver does not say which foes stand in which room, and its fights count every foe awake.
- Health is the driver's `hp`. Between coming down and the first line of a fight lies the spider's drop. 'After the last spider' is his health at the end of the fight in which the last spider fell.

| run | spiders in the barrow | health on coming down | health when the first fight is on | after the last spider | downs before the last spider fell | downs in all | alive at the end |
|---|---|---|---|---|---|---|---|
| A_guard_1 | 2 | 100 | 64 | 27 | 4 | 5 | 0 of 7 |
| B_guard_1 | 2 | 100 | 82 | 1 | 0 | 2 | 0 of 7 |
| C_guard_1 | 2 | 100 | 82 | 32 | 0 | 5 | 1 of 7 |
| B_guard_1again | (running, or no DUELS block) | | | | | | |
| A_guard_2 | 2 | 100 | 82 | 21 | 1 | 2 | 0 of 7 |
| B_guard_2 | 2 | 100 | 82 | 10 | 0 | 3 | 0 of 7 |
| C_guard_2 | 2 | 100 | 82 | 44 | 0 | 1 | 0 of 7 |
| A_guard_3 | 2 | 100 | 64 | 31 | 4 | 7 | 0 of 7 |
| B_guard_3 | 2 | 100 | 82 | 1 | 0 | 6 | 0 of 7 |
| C_guard_3 | 2 | 100 | 82 | 32 | 0 | 3 | 0 of 7 |
| A_mash_m | 2 | 100 | 64 | 36 | 3 | 7 | 0 of 7 |
| B_mash_m | 2 | 100 | 82 | 18 | 1 | 8 | 0 of 7 |
| C_mash_m | 2 | 100 | 82 | 25 | 0 | 6 | 0 of 7 |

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

B_guard_1:
```
guard 7 | 11 s | hp 82 -> 1 | swings 15, hits 6, foe hp -156, kills 2 | tells 6, hurt 14 | guards 5 dodges 0 | staggered 0 | met { "?": 8 }
guard 5 | 5 s | hp 1 -> 0 DOWN | swings 2, hits 2, foe hp -49, kills 0 | tells 2, hurt 1 | guards 2 dodges 0 | staggered 0 | met { "?": 2 }
guard 5 | 8 s | hp 5 -> 4 | swings 7, hits 2, foe hp -53, kills 2 | tells 8, hurt 2 | guards 7 dodges 0 | staggered 0 | met { "?": 3 }
guard 3 | 7 s | hp 4 -> 3 | swings 5, hits 2, foe hp -54, kills 1 | tells 2, hurt 1 | guards 3 dodges 0 | staggered 0 | met { "?": 2 }
guard 2 | 4 s | hp 3 -> 0 DOWN | swings 3, hits 2, foe hp -37, kills 0 | tells 2, hurt 1 | guards 2 dodges 0 | staggered 0 | met { "?": 2 }
guard 2 | 6 s | hp 40 -> 25 | swings 10, hits 4, foe hp -75, kills 2 | tells 3, hurt 3 | guards 3 dodges 0 | staggered 0 | met { "?": 4 }
alive 0 of 7, downs 2, prompts {  }, 101 s below
```

C_guard_1:
```
guard 6 | 8 s | hp 82 -> 64 | swings 11, hits 3, foe hp -78, kills 1 | tells 1, hurt 3 | guards 1 dodges 0 | staggered 0 | met { "?": 2 }
guard 6 | 3 s | hp 50 -> 32 | swings 5, hits 3, foe hp -78, kills 1 | tells 1, hurt 3 | guards 1 dodges 0 | staggered 0 | met { "?": 2 }
guard 5 | 11 s | hp 32 -> 0 DOWN | swings 7, hits 3, foe hp -82, kills 1 | tells 5, hurt 4 | guards 5 dodges 0 | staggered 0 | met { "?": 5 }
guard 4 | 2 s | hp 40 -> 39 | swings 3, hits 1, foe hp -24, kills 1 | tells 1, hurt 1 | guards 1 dodges 0 | staggered 0 | met { "?": 2 }
guard 3 | 6 s | hp 39 -> 39 | swings 5, hits 2, foe hp -53, kills 1 | tells 2, hurt 1 | guards 3 dodges 0 | staggered 0 | met { "?": 2 }
guard 2 | 8 s | hp 39 -> 0 DOWN | swings 9, hits 5, foe hp -92, kills 1 | tells 4, hurt 3 | guards 4 dodges 0 | staggered 0 | met { "?": 4 }
alive 1 of 7, downs 5, prompts {  }, 129 s below
```

A_guard_2:
```
guard 7 | 8 s | hp 82 -> 0 DOWN | swings 9, hits 4, foe hp -102, kills 0 | tells 5, hurt 12 | guards 4 dodges 0 | staggered 0 | met { "?": 6 }
guard 7 | 18 s | hp 36 -> 21 | swings 12, hits 4, foe hp -103, kills 3 | tells 4, hurt 4 | guards 4 dodges 0 | staggered 0 | met { "?": 3 }
guard 4 | 7 s | hp 21 -> 16 | swings 5, hits 2, foe hp -54, kills 1 | tells 4, hurt 1 | guards 4 dodges 0 | staggered 0 | met { "?": 2 }
guard 3 | 7 s | hp 16 -> 11 | swings 5, hits 2, foe hp -53, kills 1 | tells 2, hurt 1 | guards 2 dodges 0 | staggered 0 | met { "?": 2 }
guard 2 | 4 s | hp 11 -> 0 DOWN | swings 3, hits 2, foe hp -34, kills 0 | tells 2, hurt 1 | guards 2 dodges 0 | staggered 0 | met { "?": 2 }
guard 2 | 6 s | hp 40 -> 16 | swings 9, hits 4, foe hp -75, kills 2 | tells 5, hurt 3 | guards 4 dodges 0 | staggered 0 | met { "?": 4 }
alive 0 of 7, downs 2, prompts {  }, 112 s below
```

B_guard_2:
```
guard 7 | 11 s | hp 82 -> 10 | swings 15, hits 6, foe hp -154, kills 2 | tells 5, hurt 10 | guards 4 dodges 0 | staggered 0 | met { "?": 6 }
guard 5 | 11 s | hp 10 -> 0 DOWN | swings 2, hits 1, foe hp -24, kills 0 | tells 6, hurt 4 | guards 2 dodges 0 | staggered 0 | met { "?": 6 }
guard 5 | 12 s | hp 40 -> 38 | swings 10, hits 3, foe hp -78, kills 2 | tells 13, hurt 4 | guards 13 dodges 0 | staggered 0 | met { "?": 5 }
guard 3 | 6 s | hp 38 -> 37 | swings 5, hits 2, foe hp -53, kills 1 | tells 3, hurt 1 | guards 3 dodges 0 | staggered 0 | met { "?": 2 }
guard 2 | 8 s | hp 37 -> 0 DOWN | swings 7, hits 3, foe hp -51, kills 0 | tells 7, hurt 4 | guards 4 dodges 0 | staggered 0 | met { "?": 6 }
guard 2 | 6 s | hp 40 -> 25 | swings 7, hits 3, foe hp -54, kills 2 | tells 4, hurt 3 | guards 4 dodges 0 | staggered 0 | met { "?": 4 }
alive 0 of 7, downs 3, prompts {  }, 130 s below
```

C_guard_2:
```
guard 6 | 4 s | hp 82 -> 64 | swings 6, hits 3, foe hp -78, kills 1 | tells 1, hurt 3 | guards 1 dodges 0 | staggered 0 | met { "?": 2 }
guard 6 | 8 s | hp 50 -> 44 | swings 12, hits 3, foe hp -78, kills 1 | tells 1, hurt 3 | guards 1 dodges 0 | staggered 0 | met { "?": 2 }
guard 5 | 12 s | hp 44 -> 31 | swings 9, hits 4, foe hp -106, kills 2 | tells 5, hurt 2 | guards 6 dodges 0 | staggered 0 | met { "?": 3 }
guard 3 | 7 s | hp 31 -> 30 | swings 4, hits 2, foe hp -49, kills 1 | tells 3, hurt 1 | guards 3 dodges 0 | staggered 0 | met { "?": 2 }
guard 2 | 8 s | hp 30 -> 0 DOWN | swings 7, hits 4, foe hp -71, kills 0 | tells 5, hurt 4 | guards 5 dodges 0 | staggered 0 | met { "?": 5 }
guard 2 | 4 s | hp 40 -> 39 | swings 6, hits 2, foe hp -34, kills 2 | tells 3, hurt 2 | guards 2 dodges 0 | staggered 0 | met { "?": 3 }
alive 0 of 7, downs 1, prompts {  }, 99 s below
```

A_guard_3:
```
guard 7 | 8 s | hp 64 -> 0 DOWN | swings 7, hits 4, foe hp -102, kills 0 | tells 6, hurt 9 | guards 4 dodges 0 | staggered 0 | met { "?": 5 }
guard 7 | 8 s | hp 38 -> 0 DOWN | swings 6, hits 3, foe hp -78, kills 1 | tells 7, hurt 6 | guards 5 dodges 0 | staggered 0 | met { "?": 5 }
guard 6 | 7 s | hp 38 -> 31 | swings 8, hits 1, foe hp -29, kills 2 | tells 2, hurt 1 | guards 2 dodges 0 | staggered 0 | met { "?": 2 }
guard 4 | 7 s | hp 31 -> 27 | swings 5, hits 2, foe hp -53, kills 1 | tells 4, hurt 1 | guards 5 dodges 0 | staggered 0 | met { "?": 2 }
guard 3 | 7 s | hp 27 -> 22 | swings 5, hits 2, foe hp -49, kills 1 | tells 3, hurt 1 | guards 3 dodges 0 | staggered 0 | met { "?": 2 }
guard 2 | 6 s | hp 22 -> 0 DOWN | swings 6, hits 3, foe hp -54, kills 1 | tells 3, hurt 2 | guards 3 dodges 0 | staggered 0 | met { "?": 3 }
guard 2 | 6 s | hp 40 -> 0 DOWN | swings 6, hits 4, foe hp -75, kills 0 | tells 6, hurt 4 | guards 4 dodges 0 | staggered 0 | met { "?": 5 }
guard 2 | 4 s | hp 26 -> 15 | swings 3, hits 0, foe hp -0, kills 2 | tells 2, hurt 2 | guards 2 dodges 0 | staggered 0 | met { "?": 3 }
alive 0 of 7, downs 7, prompts {  }, 162 s below
```

B_guard_3:
```
guard 7 | 9 s | hp 82 -> 1 | swings 15, hits 6, foe hp -154, kills 2 | tells 5, hurt 9 | guards 4 dodges 0 | staggered 0 | met { "?": 7 }
guard 5 | 5 s | hp 1 -> 0 DOWN | swings 2, hits 1, foe hp -29, kills 0 | tells 1, hurt 0 | guards 1 dodges 0 | staggered 0 | met { "?": 1 }
guard 5 | 14 s | hp 40 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 10, hurt 8 | guards 3 dodges 0 | staggered 0 | met { "?": 10 }
guard 5 | 11 s | hp 40 -> 15 | swings 8, hits 3, foe hp -78, kills 2 | tells 10, hurt 4 | guards 9 dodges 0 | staggered 0 | met { "?": 5 }
guard 3 | 7 s | hp 15 -> 15 | swings 5, hits 2, foe hp -53, kills 1 | tells 2, hurt 1 | guards 3 dodges 0 | staggered 0 | met { "?": 2 }
guard 2 | 6 s | hp 15 -> 0 DOWN | swings 6, hits 3, foe hp -54, kills 1 | tells 3, hurt 2 | guards 3 dodges 0 | staggered 0 | met { "?": 3 }
guard 2 | 6 s | hp 40 -> 13 | swings 8, hits 4, foe hp -72, kills 2 | tells 4, hurt 3 | guards 4 dodges 0 | staggered 0 | met { "?": 4 }
alive 0 of 7, downs 6, prompts {  }, 156 s below
```

C_guard_3:
```
guard 6 | 4 s | hp 82 -> 64 | swings 7, hits 3, foe hp -78, kills 1 | tells 1, hurt 3 | guards 1 dodges 0 | staggered 0 | met { "?": 2 }
guard 6 | 3 s | hp 50 -> 32 | swings 6, hits 3, foe hp -78, kills 1 | tells 1, hurt 3 | guards 1 dodges 0 | staggered 0 | met { "?": 2 }
guard 5 | 11 s | hp 32 -> 0 DOWN | swings 7, hits 3, foe hp -82, kills 1 | tells 5, hurt 4 | guards 5 dodges 0 | staggered 0 | met { "?": 5 }
guard 4 | 2 s | hp 40 -> 39 | swings 3, hits 1, foe hp -24, kills 1 | tells 2, hurt 1 | guards 1 dodges 0 | staggered 0 | met { "?": 2 }
guard 3 | 6 s | hp 39 -> 39 | swings 5, hits 2, foe hp -53, kills 1 | tells 3, hurt 1 | guards 3 dodges 0 | staggered 0 | met { "?": 2 }
guard 2 | 9 s | hp 39 -> 23 | swings 13, hits 6, foe hp -109, kills 2 | tells 5, hurt 4 | guards 4 dodges 0 | staggered 0 | met { "?": 5 }
alive 0 of 7, downs 3, prompts {  }, 106 s below
```

A_mash_m:
```
mash 7 | 5 s | hp 64 -> 0 DOWN | swings 13, hits 4, foe hp -102, kills 0 | tells 4, hurt 5 | guards 0 dodges 0 | staggered 0 | met { "?": 4 }
mash 7 | 2 s | hp 5 -> 0 DOWN | swings 5, hits 1, foe hp -25, kills 1 | tells 1, hurt 0 | guards 0 dodges 0 | staggered 0 | met { "?": 1 }
mash 6 | 2 s | hp 38 -> 36 | swings 5, hits 1, foe hp -24, kills 1 | tells 0, hurt 1 | guards 0 dodges 0 | staggered 0 | met { "?": 1 }
mash 5 | 7 s | hp 36 -> 0 DOWN | swings 12, hits 3, foe hp -73, kills 1 | tells 3, hurt 2 | guards 0 dodges 0 | staggered 0 | met { "?": 3 }
mash 4 | 1 s | hp 40 -> 40 | swings 3, hits 1, foe hp -25, kills 1 | tells 1, hurt 0 | guards 0 dodges 0 | staggered 0 | met { "?": 1 }
mash 3 | 3 s | hp 40 -> 29 | swings 6, hits 2, foe hp -49, kills 1 | tells 2, hurt 1 | guards 0 dodges 0 | staggered 0 | met { "?": 2 }
mash 2 | 7 s | hp 29 -> 0 DOWN | swings 16, hits 6, foe hp -109, kills 1 | tells 4, hurt 2 | guards 0 dodges 0 | staggered 0 | met { "?": 3 }
mash 2 | 4 s | hp 40 -> 5 | swings 11, hits 1, foe hp -20, kills 2 | tells 3, hurt 2 | guards 0 dodges 0 | staggered 0 | met { "?": 3 }
alive 0 of 7, downs 7, prompts {  }, 141 s below
```

B_mash_m:
```
mash 7 | 6 s | hp 82 -> 0 DOWN | swings 17, hits 4, foe hp -102, kills 1 | tells 5, hurt 7 | guards 0 dodges 0 | staggered 0 | met { "?": 5 }
mash 6 | 3 s | hp 36 -> 18 | swings 7, hits 2, foe hp -49, kills 1 | tells 1, hurt 3 | guards 0 dodges 0 | staggered 0 | met { "?": 2 }
mash 5 | 6 s | hp 18 -> 0 DOWN | swings 7, hits 2, foe hp -49, kills 0 | tells 2, hurt 1 | guards 0 dodges 0 | staggered 0 | met { "?": 2 }
mash 5 | 1 s | hp 5 -> 0 DOWN | swings 2, hits 1, foe hp -29, kills 0 | tells 1, hurt 0 | guards 0 dodges 0 | staggered 0 | met { "?": 1 }
mash 5 | 2 s | hp 6 -> 6 | swings 5, hits 1, foe hp -24, kills 2 | tells 3, hurt 0 | guards 0 dodges 0 | staggered 0 | met { "?": 1 }
mash 3 | 2 s | hp 6 -> 0 DOWN | swings 2, hits 1, foe hp -24, kills 0 | tells 1, hurt 0 | guards 0 dodges 0 | staggered 0 | met { "?": 1 }
mash 3 | 3 s | hp 40 -> 29 | swings 6, hits 1, foe hp -29, kills 1 | tells 2, hurt 1 | guards 0 dodges 0 | staggered 0 | met { "?": 2 }
mash 2 | 5 s | hp 29 -> 0 DOWN | swings 11, hits 4, foe hp -75, kills 1 | tells 3, hurt 1 | guards 0 dodges 0 | staggered 0 | met { "?": 2 }
mash 2 | 4 s | hp 40 -> 13 | swings 12, hits 3, foe hp -54, kills 2 | tells 3, hurt 2 | guards 0 dodges 0 | staggered 0 | met { "?": 3 }
alive 0 of 7, downs 8, prompts {  }, 150 s below
```

C_mash_m:
```
mash 6 | 4 s | hp 82 -> 57 | swings 11, hits 3, foe hp -78, kills 1 | tells 1, hurt 3 | guards 0 dodges 0 | staggered 0 | met { "?": 2 }
mash 6 | 4 s | hp 43 -> 25 | swings 9, hits 3, foe hp -78, kills 1 | tells 1, hurt 3 | guards 0 dodges 0 | staggered 0 | met { "?": 2 }
mash 5 | 6 s | hp 25 -> 0 DOWN | swings 7, hits 2, foe hp -49, kills 0 | tells 2, hurt 1 | guards 0 dodges 0 | staggered 0 | met { "?": 2 }
mash 5 | 3 s | hp 17 -> 17 | swings 8, hits 2, foe hp -53, kills 2 | tells 1, hurt 0 | guards 0 dodges 0 | staggered 0 | met { "?": 1 }
mash 3 | 3 s | hp 17 -> 5 | swings 6, hits 2, foe hp -49, kills 1 | tells 2, hurt 1 | guards 0 dodges 0 | staggered 0 | met { "?": 2 }
mash 2 | 2 s | hp 5 -> 0 DOWN | swings 4, hits 2, foe hp -34, kills 0 | tells 1, hurt 0 | guards 0 dodges 0 | staggered 0 | met { "?": 1 }
mash 2 | 3 s | hp 40 -> 0 DOWN | swings 7, hits 1, foe hp -20, kills 1 | tells 2, hurt 1 | guards 0 dodges 0 | staggered 0 | met { "?": 2 }
mash 2 | 5 s | hp 40 -> 0 DOWN | swings 13, hits 4, foe hp -71, kills 1 | tells 4, hurt 2 | guards 0 dodges 0 | staggered 0 | met { "?": 3 }
mash 2 | 3 s | hp 40 -> 19 | swings 7, hits 1, foe hp -20, kills 2 | tells 3, hurt 1 | guards 0 dodges 0 | staggered 0 | met { "?": 2 }
alive 0 of 7, downs 6, prompts {  }, 131 s below
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| pt_barrow_A_guard_1 | PASS | 214 | 2.5 |  |
| pt_barrow_A_guard_2 | PASS | 174 | 2.4 |  |
| pt_barrow_A_guard_3 | PASS | 226 | 2.5 |  |
| pt_barrow_A_mash_m | PASS | 204 | 2.5 |  |
| pt_barrow_B_guard_1 | PASS | 166 | 2.4 |  |
| pt_barrow_B_guard_2 | PASS | 194 | 2.4 |  |
| pt_barrow_B_guard_3 | PASS | 224 | 2.5 |  |
| pt_barrow_B_mash_m | PASS | 222 | 2.5 |  |
| pt_barrow_C_guard_1 | PASS | 192 | 2.4 |  |
| pt_barrow_C_guard_2 | PASS | 166 | 2.5 |  |
| pt_barrow_C_guard_3 | PASS | 170 | 2.4 |  |
| pt_barrow_C_mash_m | PASS | 198 | 2.5 |  |

To come: pt_barrow_B_guard_1again
