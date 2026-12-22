# Result 1222_210336_weapons-barrow (final)
- branch: claude/fix-playtest2-fights @ fb787b79 and two more trees, see below; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 13 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 13 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- **In short.** Guarding, he went down before the two spiders were dead 4, 1 and 4 times on A (the base) and never on B or C. On B it is close: 1, 10 and 1 health left after the last spider. On C it is 32, 44 and 32. Later rooms still put him down: 5, 2, 7 times in all on A; 2, 3, 6 on B; 5, 1, 3 on C. Mashing: 7, 8 and 6 times. Three runs a tree show the spiders' change clearly, not the difference in downs between B and C.
- On A his health after the last spider is what he got back by getting up, so it does not compare with B and C.
- **The repeat of B's first run (B_guard_1again) ended in a loop: 28 downs, 826 s below, 5 of 7 foes alive.** Both spiders fell without a down (1 health left), then one was enough: he got up with 40 health, five foes were awake, and in nearly every fight after that he struck 0 blows, was hurt about once in 1.2 s and lay down again. In 60 s: 48 blows told, 48 hurts, guard up once and held, 0 swings. So a beginner who only guards, once caught by the group at 40 health, never gets to strike. Whether the game gives him no opening or the driver never sees one, this run cannot say; it did not happen in the other twelve. This run is not in the counts above.
- B_guard_1 itself had a heavy suite (test_region_valley_build) beside it, hence the repeat; the repeat had one light suite at most, and later three.
- Trees: A = b0ed0215; B = fb787b79; C = B with abf0a0a5 (claude/prod-dungeon-ends) merged, clean, not pushed. Driver from claude/cloud-qa-pt2, not committed. Real time, one run at a time, one other test job beside; the driver always boots seed 11.
- The barrow is always the game's own `dungeon_portal` in Belorgard (Hollowbone Barrow, seed 11): **it has two giant spiders** (barrow_giant_spider_3 and _4, 90 hp each, lurking), so this is the case of two. The vestibule is empty; the first room is the study (room_3), where the first spider drops on him. The driver does not say which foes stand in which room, and its fights count every foe awake.
- Health is the driver's `hp`. Between coming down and the first line of a fight lies the spider's drop. 'After the last spider' is his health at the end of the fight in which the last spider fell.

| run | spiders in the barrow | health on coming down | health when the first fight is on | after the last spider | downs before the last spider fell | downs in all | alive at the end |
|---|---|---|---|---|---|---|---|
| A_guard_1 | 2 | 100 | 64 | 27 | 4 | 5 | 0 of 7 |
| B_guard_1 | 2 | 100 | 82 | 1 | 0 | 2 | 0 of 7 |
| C_guard_1 | 2 | 100 | 82 | 32 | 0 | 5 | 1 of 7 |
| B_guard_1again | 2 | 100 | 64 | 1 | 0 | 28 | 5 of 7 |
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

B_guard_1again:
```
guard 7 | 13 s | hp 64 -> 1 | swings 15, hits 6, foe hp -154, kills 2 | tells 6, hurt 13 | guards 4 dodges 0 | staggered 0 | met { "?": 7 }
guard 5 | 5 s | hp 1 -> 0 DOWN | swings 2, hits 1, foe hp -24, kills 0 | tells 2, hurt 1 | guards 2 dodges 0 | staggered 0 | met { "?": 2 }
guard 5 | 10 s | hp 40 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 7, hurt 5 | guards 1 dodges 0 | staggered 0 | met { "?": 7 }
guard 5 | 60 s | hp 40 -> 12 | swings 0, hits 0, foe hp -0, kills 0 | tells 48, hurt 48 | guards 48 dodges 0 | staggered 0 | met { "?": 49 }
guard 5 | 27 s | hp 12 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 22, hurt 21 | guards 22 dodges 0 | staggered 0 | met { "?": 22 }
guard 5 | 9 s | hp 40 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 6, hurt 5 | guards 2 dodges 0 | staggered 0 | met { "?": 6 }
guard 5 | 18 s | hp 29 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 15, hurt 13 | guards 1 dodges 0 | staggered 0 | met { "?": 15 }
guard 5 | 60 s | hp 28 -> 0 | swings 0, hits 0, foe hp -0, kills 0 | tells 49, hurt 48 | guards 1 dodges 0 | staggered 0 | met { "?": 49 }
guard 5 | 0 s | hp 0 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 1, hurt 0 | guards 1 dodges 0 | staggered 0 | met { "?": 1 }
guard 5 | 60 s | hp 40 -> 12 | swings 0, hits 0, foe hp -0, kills 0 | tells 48, hurt 48 | guards 1 dodges 0 | staggered 0 | met { "?": 49 }
guard 5 | 27 s | hp 12 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 22, hurt 21 | guards 1 dodges 0 | staggered 0 | met { "?": 22 }
guard 5 | 12 s | hp 40 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 7, hurt 6 | guards 1 dodges 0 | staggered 0 | met { "?": 7 }
guard 5 | 12 s | hp 40 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 10, hurt 9 | guards 1 dodges 0 | staggered 0 | met { "?": 10 }
guard 5 | 11 s | hp 40 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 9, hurt 7 | guards 1 dodges 0 | staggered 0 | met { "?": 9 }
guard 5 | 8 s | hp 40 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 7, hurt 6 | guards 1 dodges 0 | staggered 0 | met { "?": 7 }
guard 5 | 15 s | hp 40 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 12, hurt 11 | guards 2 dodges 0 | staggered 0 | met { "?": 12 }
guard 5 | 17 s | hp 40 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 14, hurt 13 | guards 1 dodges 0 | staggered 0 | met { "?": 14 }
guard 5 | 60 s | hp 40 -> 12 | swings 0, hits 0, foe hp -0, kills 0 | tells 49, hurt 48 | guards 1 dodges 0 | staggered 0 | met { "?": 49 }
guard 5 | 28 s | hp 12 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 23, hurt 21 | guards 1 dodges 0 | staggered 0 | met { "?": 23 }
guard 5 | 19 s | hp 40 -> 0 DOWN | swings 0, hits 0, foe hp -0, kills 0 | tells 15, hurt 14 | guards 1 dodges 0 | staggered 0 | met { "?": 15 }
guard 5 | 59 s | hp 40 -> 0 DOWN | swings 1, hits 1, foe hp -25, kills 0 | tells 47, hurt 46 | guards 46 dodges 0 | staggered 0 | met { "?": 47 }
alive 5 of 7, downs 28, prompts {  }, 826 s below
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
| pt_barrow_B_guard_1again | PASS | 894 | 2.5 |  |
| pt_barrow_B_guard_2 | PASS | 194 | 2.4 |  |
| pt_barrow_B_guard_3 | PASS | 224 | 2.5 |  |
| pt_barrow_B_mash_m | PASS | 222 | 2.5 |  |
| pt_barrow_C_guard_1 | PASS | 192 | 2.4 |  |
| pt_barrow_C_guard_2 | PASS | 166 | 2.5 |  |
| pt_barrow_C_guard_3 | PASS | 170 | 2.4 |  |
| pt_barrow_C_mash_m | PASS | 198 | 2.5 |  |
