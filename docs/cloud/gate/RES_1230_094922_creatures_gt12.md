# Result 1230_094922_creatures_gt12 (complete, by GT12, 10:16 UTC)
- branch: claude/prod-creatures-rooms @ bb44f660b6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **0 pass, 2 not, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

A measurement; both runs give the same lines. Everything it prints:
```
== test_lord_rooms ==
  [FAIL] ROOM barrow_king upright 2.45, falls or reels 2.45: barrow2 100/100, barrow3 100/100, barrow5 100/100, catacomb2 99/99, catacomb3 99/99, catacomb5 98/98, crypt2 100/100, crypt3 100/100, crypt5 100/100
  [FAIL] ROOM bone_lich upright 2.35, falls or reels 2.65: catacomb2 99/99, catacomb3 99/98, catacomb5 98/98, crypt2 100/99, crypt3 100/100, crypt5 100/100, spire2 100/100, spire3 100/100, spire5 100/100, vault_lib2 99/99, vault_lib3 100/100, vault_lib5 100/99, cult_shri2 99/99, cult_shri3 100/100, cult_shri5 100/100
  [FAIL] ROOM bandit_captain upright 1.82, falls or reels 2.24: ruin_hide2 100/99, ruin_hide3 100/96, ruin_hide5 100/100, siege_tun2 93/91, siege_tun3 94/89, siege_tun5 91/88, mine2 100/96, mine3 95/93, mine5 90/87
  [FAIL] ROOM house_founder upright 2.37, falls or reels 2.65: crypt2 100/99, crypt3 100/100, crypt5 100/100
  [FAIL] ROOM forge_thrall upright 2.67, falls or reels 2.85: delve_hol2 97/97, delve_hol3 99/99, delve_hol5 98/98
  [FAIL] ROOM goblin_warchief upright 2.21, falls or reels 2.36: mine2 96/96, mine3 93/90, mine5 87/84, delve_hol2 97/97, delve_hol3 99/99, delve_hol5 98/98, warren2 91/87, warren3 89/87, warren5 80/78, cave2 92/90, cave3 90/88, cave5 92/88
  [FAIL] ROOM pillar_troll upright 3.64, falls or reels 3.49: mine2 76/76, mine3 11/11, mine5 0/0, delve_hol2 96/96, delve_hol3 95/95, delve_hol5 94/94, cave2 15/15, cave3 47/47, cave5 0/0, lair2 38/38, lair3 41/41, lair5 39/39, beast_nes2 23/23, beast_nes3 0/0, beast_nes5 27/27
  [FAIL] ROOM rat_king upright 1.68, falls or reels 1.78: warren2 95/93, warren3 96/93, warren5 89/84, sewer2 100/100, sewer3 99/99, sewer5 100/100, oubliette2 99/99, oubliette3 98/98, oubliette5 100/100
  [FAIL] ROOM den_mother upright 2.79, falls or reels 2.75: cave2 84/84, cave3 87/87, cave5 82/82, lair2 82/82, lair3 86/86, lair5 85/85, beast_nes2 77/77, beast_nes3 71/71, beast_nes5 85/85
  [FAIL] ROOM deep_serpent upright 3.03, falls or reels 3.68: cave2 53/15, cave3 73/47, cave5 49/0, lair2 72/38, lair3 76/41, lair5 64/39, beast_nes2 62/23, beast_nes3 47/0, beast_nes5 59/27, sunken_te2 100/93, sunken_te3 99/98, sunken_te5 100/97, flooded_d2 84/8, flooded_d3 65/0, flooded_d5 65/11, smugglers2 76/8, smugglers3 91/63, smugglers5 81/13
  [FAIL] ROOM naga_oracle upright 3.26, falls or reels 3.59: cult_shri2 98/96, cult_shri3 100/97, cult_shri5 98/98, sunken_te2 100/93, sunken_te3 99/98, sunken_te5 100/98, flooded_d2 66/16, flooded_d3 42/2, flooded_d5 47/17
  [FAIL] ROOM flood_spirit upright 2.96, falls or reels 3.25: sewer2 99/95, sewer3 98/95, sewer5 100/100, sunken_te2 100/100, sunken_te3 99/99, sunken_te5 100/100, flooded_d2 88/66, flooded_d3 70/42, flooded_d5 69/47
  [FAIL] ROOM obsidian_warden upright 2.99, falls or reels 2.99: spire2 100/100, spire3 100/100, spire5 99/99, vault_lib2 99/99, vault_lib3 96/96, vault_lib5 99/99, delve_hol2 97/97, delve_hol3 99/99, delve_hol5 98/98, geode2 84/84, geode3 44/44, geode5 85/85, lava_dept2 72/72, lava_dept3 78/78, lava_dept5 73/73
  [FAIL] ROOM ember_wyrm upright 2.58, falls or reels 3.26: lava_dept2 88/40, lava_dept3 91/54, lava_dept5 89/51
  [FAIL] ROOM basilisk upright 2.41, falls or reels 3.83: ruin_hide2 99/98, ruin_hide3 96/91, ruin_hide5 100/95, lair2 88/28, lair3 90/30, lair5 90/33, beast_nes2 86/7, beast_nes3 82/0, beast_nes5 90/12
  [FAIL] ROOM bog_hag upright 3.31, falls or reels 4.44: cult_shri2 98/67, cult_shri3 100/97, cult_shri5 98/90, sunken_te2 100/28, sunken_te3 99/55, sunken_te5 100/96, blight2 8/0, blight3 2/0, blight5 5/0, haunted_m2 98/58, haunted_m3 100/61, haunted_m5 99/59, fey_hollo2 92/9, fey_hollo3 97/21, fey_hollo5 88/19
  [FAIL] ROOM roost_dragon upright 13.53, falls or reels 17.12: dragon_ro2 0/0, dragon_ro3 0/0, dragon_ro5 0/0
  [FAIL] ROOM hive_queen upright 2.90, falls or reels 2.91: insect_hi2 31/31, insect_hi3 36/36, insect_hi5 97/97
  [FAIL] ROOM grey_lady upright 2.96, falls or reels 3.01: crypt2 97/97, crypt3 97/97, crypt5 100/100, haunted_m2 98/98, haunted_m3 100/100, haunted_m5 99/99
  [FAIL] ROOM rime_wight upright 2.99, falls or reels 2.88: ice_caver2 82/82, ice_caver3 91/91, ice_caver5 92/92
  [FAIL] ROOM thorn_queen upright 3.08, falls or reels 3.08: fey_hollo2 98/98, fey_hollo3 100/100, fey_hollo5 98/98
  [FAIL] ROOM cult_hierophant upright 3.08, falls or reels 3.48: catacomb2 95/91, catacomb3 98/96, catacomb5 96/96, spire2 99/77, spire3 100/97, spire5 97/61, cult_shri2 98/98, cult_shri3 100/99, cult_shri5 100/98, ruin_hide2 99/98, ruin_hide3 91/91, ruin_hide5 95/95, blight2 24/0, blight3 8/0, blight5 16/1
SUMMARY measured (every line above is a measure, marked FAIL so that it is shown)
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_lord_rooms.again | bb44f660 | **FAIL** rc=1 | 240 | 5.0 | 0 | 0 |
| test_lord_rooms | bb44f660 | **FAIL** rc=1 | 279 | 5.0 | 0 | 0 |

**test_lord_rooms.again** @ bb44f660 (rc=1, 240 s)
```
  [FAIL] ROOM barrow_king upright 2.45, falls or reels 2.45: barrow2 100/100, barrow3 100/100, barrow5 100/100, catacomb2 99/99, catacomb3 99/99, catacomb5 98/98, crypt2 100/100, crypt3 100/100, crypt5 100/100
  [FAIL] ROOM bone_lich upright 2.35, falls or reels 2.65: catacomb2 99/99, catacomb3 99/98, catacomb5 98/98, crypt2 100/99, crypt3 100/100, crypt5 100/100, spire2 100/100, spire3 100/100, spire5 100/100, vault_lib2 99/99, vault_lib3 100/100, vault_lib5 100/99, cult_shri2 99/99, cult_shri3 100/100, cult_shri5 100/100
  [FAIL] ROOM bandit_captain upright 1.82, falls or reels 2.24: ruin_hide2 100/99, ruin_hide3 100/96, ruin_hide5 100/100, siege_tun2 93/91, siege_tun3 94/89, siege_tun5 91/88, mine2 100/96, mine3 95/93, mine5 90/87
  [FAIL] ROOM house_founder upright 2.37, falls or reels 2.65: crypt2 100/99, crypt3 100/100, crypt5 100/100
  [FAIL] ROOM forge_thrall upright 2.67, falls or reels 2.85: delve_hol2 97/97, delve_hol3 99/99, delve_hol5 98/98
  [FAIL] ROOM goblin_warchief upright 2.21, falls or reels 2.36: mine2 96/96, mine3 93/90, mine5 87/84, delve_hol2 97/97, delve_hol3 99/99, delve_hol5 98/98, warren2 91/87, warren3 89/87, warren5 80/78, cave2 92/90, cave3 90/88, cave5 92/88
  [FAIL] ROOM pillar_troll upright 3.64, falls or reels 3.49: mine2 76/76, mine3 11/11, mine5 0/0, delve_hol2 96/96, delve_hol3 95/95, delve_hol5 94/94, cave2 15/15, cave3 47/47, cave5 0/0, lair2 38/38, lair3 41/41, lair5 39/39, beast_nes2 23/23, beast_nes3 0/0, beast_nes5 27/27
  [FAIL] ROOM rat_king upright 1.68, falls or reels 1.78: warren2 95/93, warren3 96/93, warren5 89/84, sewer2 100/100, sewer3 99/99, sewer5 100/100, oubliette2 99/99, oubliette3 98/98, oubliette5 100/100
  [FAIL] ROOM den_mother upright 2.79, falls or reels 2.75: cave2 84/84, cave3 87/87, cave5 82/82, lair2 82/82, lair3 86/86, lair5 85/85, beast_nes2 77/77, beast_nes3 71/71, beast_nes5 85/85
  [FAIL] ROOM deep_serpent upright 3.03, falls or reels 3.68: cave2 53/15, cave3 73/47, cave5 49/0, lair2 72/38, lair3 76/41, lair5 64/39, beast_nes2 62/23, beast_nes3 47/0, beast_nes5 59/27, sunken_te2 100/93, sunken_te3 99/98, sunken_te5 100/97, flooded_d2 84/8, flooded_d3 65/0, flooded_d5 65/11, smugglers2 76/8, smugglers3 91/63, smugglers5 81/13
  [FAIL] ROOM naga_oracle upright 3.26, falls or reels 3.59: cult_shri2 98/96, cult_shri3 100/97, cult_shri5 98/98, sunken_te2 100/93, sunken_te3 99/98, sunken_te5 100/98, flooded_d2 66/16, flooded_d3 42/2, flooded_d5 47/17
  [FAIL] ROOM flood_spirit upright 2.96, falls or reels 3.25: sewer2 99/95, sewer3 98/95, sewer5 100/100, sunken_te2 100/100, sunken_te3 99/99, sunken_te5 100/100, flooded_d2 88/66, flooded_d3 70/42, flooded_d5 69/47
  [FAIL] ROOM obsidian_warden upright 2.99, falls or reels 2.99: spire2 100/100, spire3 100/100, spire5 99/99, vault_lib2 99/99, vault_lib3 96/96, vault_lib5 99/99, delve_hol2 97/97, delve_hol3 99/99, delve_hol5 98/98, geode2 84/84, geode3 44/44, geode5 85/85, lava_dept2 72/72, lava_dept3 78/78, lava_dept5 73/73
  [FAIL] ROOM ember_wyrm upright 2.58, falls or reels 3.26: lava_dept2 88/40, lava_dept3 91/54, lava_dept5 89/51
  [FAIL] ROOM basilisk upright 2.41, falls or reels 3.83: ruin_hide2 99/98, ruin_hide3 96/91, ruin_hide5 100/95, lair2 88/28, lair3 90/30, lair5 90/33, beast_nes2 86/7, beast_nes3 82/0, beast_nes5 90/12
  [FAIL] ROOM bog_hag upright 3.31, falls or reels 4.44: cult_shri2 98/67, cult_shri3 100/97, cult_shri5 98/90, sunken_te2 100/28, sunken_te3 99/55, sunken_te5 100/96, blight2 8/0, blight3 2/0, blight5 5/0, haunted_m2 98/58, haunted_m3 100/61, haunted_m5 99/59, fey_hollo2 92/9, fey_hollo3 97/21, fey_hollo5 88/19
  [FAIL] ROOM roost_dragon upright 13.53, falls or reels 17.12: dragon_ro2 0/0, dragon_ro3 0/0, dragon_ro5 0/0
  [FAIL] ROOM hive_queen upright 2.90, falls or reels 2.91: insect_hi2 31/31, insect_hi3 36/36, insect_hi5 97/97
  [FAIL] ROOM grey_lady upright 2.96, falls or reels 3.01: crypt2 97/97, crypt3 97/97, crypt5 100/100, haunted_m2 98/98, haunted_m3 100/100, haunted_m5 99/99
  [FAIL] ROOM rime_wight upright 2.99, falls or reels 2.88: ice_caver2 82/82, ice_caver3 91/91, ice_caver5 92/92
```

**test_lord_rooms** @ bb44f660 (rc=1, 279 s)
```
  [FAIL] ROOM barrow_king upright 2.45, falls or reels 2.45: barrow2 100/100, barrow3 100/100, barrow5 100/100, catacomb2 99/99, catacomb3 99/99, catacomb5 98/98, crypt2 100/100, crypt3 100/100, crypt5 100/100
  [FAIL] ROOM bone_lich upright 2.35, falls or reels 2.65: catacomb2 99/99, catacomb3 99/98, catacomb5 98/98, crypt2 100/99, crypt3 100/100, crypt5 100/100, spire2 100/100, spire3 100/100, spire5 100/100, vault_lib2 99/99, vault_lib3 100/100, vault_lib5 100/99, cult_shri2 99/99, cult_shri3 100/100, cult_shri5 100/100
  [FAIL] ROOM bandit_captain upright 1.82, falls or reels 2.24: ruin_hide2 100/99, ruin_hide3 100/96, ruin_hide5 100/100, siege_tun2 93/91, siege_tun3 94/89, siege_tun5 91/88, mine2 100/96, mine3 95/93, mine5 90/87
  [FAIL] ROOM house_founder upright 2.37, falls or reels 2.65: crypt2 100/99, crypt3 100/100, crypt5 100/100
  [FAIL] ROOM forge_thrall upright 2.67, falls or reels 2.85: delve_hol2 97/97, delve_hol3 99/99, delve_hol5 98/98
  [FAIL] ROOM goblin_warchief upright 2.21, falls or reels 2.36: mine2 96/96, mine3 93/90, mine5 87/84, delve_hol2 97/97, delve_hol3 99/99, delve_hol5 98/98, warren2 91/87, warren3 89/87, warren5 80/78, cave2 92/90, cave3 90/88, cave5 92/88
  [FAIL] ROOM pillar_troll upright 3.64, falls or reels 3.49: mine2 76/76, mine3 11/11, mine5 0/0, delve_hol2 96/96, delve_hol3 95/95, delve_hol5 94/94, cave2 15/15, cave3 47/47, cave5 0/0, lair2 38/38, lair3 41/41, lair5 39/39, beast_nes2 23/23, beast_nes3 0/0, beast_nes5 27/27
  [FAIL] ROOM rat_king upright 1.68, falls or reels 1.78: warren2 95/93, warren3 96/93, warren5 89/84, sewer2 100/100, sewer3 99/99, sewer5 100/100, oubliette2 99/99, oubliette3 98/98, oubliette5 100/100
  [FAIL] ROOM den_mother upright 2.79, falls or reels 2.75: cave2 84/84, cave3 87/87, cave5 82/82, lair2 82/82, lair3 86/86, lair5 85/85, beast_nes2 77/77, beast_nes3 71/71, beast_nes5 85/85
  [FAIL] ROOM deep_serpent upright 3.03, falls or reels 3.68: cave2 53/15, cave3 73/47, cave5 49/0, lair2 72/38, lair3 76/41, lair5 64/39, beast_nes2 62/23, beast_nes3 47/0, beast_nes5 59/27, sunken_te2 100/93, sunken_te3 99/98, sunken_te5 100/97, flooded_d2 84/8, flooded_d3 65/0, flooded_d5 65/11, smugglers2 76/8, smugglers3 91/63, smugglers5 81/13
  [FAIL] ROOM naga_oracle upright 3.26, falls or reels 3.59: cult_shri2 98/96, cult_shri3 100/97, cult_shri5 98/98, sunken_te2 100/93, sunken_te3 99/98, sunken_te5 100/98, flooded_d2 66/16, flooded_d3 42/2, flooded_d5 47/17
  [FAIL] ROOM flood_spirit upright 2.96, falls or reels 3.25: sewer2 99/95, sewer3 98/95, sewer5 100/100, sunken_te2 100/100, sunken_te3 99/99, sunken_te5 100/100, flooded_d2 88/66, flooded_d3 70/42, flooded_d5 69/47
  [FAIL] ROOM obsidian_warden upright 2.99, falls or reels 2.99: spire2 100/100, spire3 100/100, spire5 99/99, vault_lib2 99/99, vault_lib3 96/96, vault_lib5 99/99, delve_hol2 97/97, delve_hol3 99/99, delve_hol5 98/98, geode2 84/84, geode3 44/44, geode5 85/85, lava_dept2 72/72, lava_dept3 78/78, lava_dept5 73/73
  [FAIL] ROOM ember_wyrm upright 2.58, falls or reels 3.26: lava_dept2 88/40, lava_dept3 91/54, lava_dept5 89/51
  [FAIL] ROOM basilisk upright 2.41, falls or reels 3.83: ruin_hide2 99/98, ruin_hide3 96/91, ruin_hide5 100/95, lair2 88/28, lair3 90/30, lair5 90/33, beast_nes2 86/7, beast_nes3 82/0, beast_nes5 90/12
  [FAIL] ROOM bog_hag upright 3.31, falls or reels 4.44: cult_shri2 98/67, cult_shri3 100/97, cult_shri5 98/90, sunken_te2 100/28, sunken_te3 99/55, sunken_te5 100/96, blight2 8/0, blight3 2/0, blight5 5/0, haunted_m2 98/58, haunted_m3 100/61, haunted_m5 99/59, fey_hollo2 92/9, fey_hollo3 97/21, fey_hollo5 88/19
  [FAIL] ROOM roost_dragon upright 13.53, falls or reels 17.12: dragon_ro2 0/0, dragon_ro3 0/0, dragon_ro5 0/0
  [FAIL] ROOM hive_queen upright 2.90, falls or reels 2.91: insect_hi2 31/31, insect_hi3 36/36, insect_hi5 97/97
  [FAIL] ROOM grey_lady upright 2.96, falls or reels 3.01: crypt2 97/97, crypt3 97/97, crypt5 100/100, haunted_m2 98/98, haunted_m3 100/100, haunted_m5 99/99
  [FAIL] ROOM rime_wight upright 2.99, falls or reels 2.88: ice_caver2 82/82, ice_caver3 91/91, ice_caver5 92/92
```
