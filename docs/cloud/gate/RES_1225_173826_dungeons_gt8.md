# Result 1225_173826_dungeons_gt8 (final, 17:54 UTC, by GT8)
- branch: claude/prod-spire@2342ee13; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| byhand_s1_site_12 | **FAIL** | 1 | 678 | 0 | 0 |

**byhand_s1_site_12** (rc=1, 678 s)
```
PASS lines: 20
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
  bot hands a=1 t=0s lv=0 room=L0R02 seen=1 hp=100 deaths=0 ms=278944 { "mount": 5702, "refresh": 1439 }
   step
   task s clue:clue:sec1:plan path=1
  bot hands a=2 t=6s lv=0 room=L0R02 seen=1 hp=100 deaths=0 ms=279011 { "mount": 5702, "refresh": 1439, "flood": 48, "tick": 1, "ticks": 25 }
   step
   task s mark:shortcut path=15
  bot hands a=3 t=14s lv=0 room=L0R02 seen=1 hp=100 deaths=0 ms=279104 { "mount": 5702, "refresh": 1439, "flood": 95, "tick": 27, "ticks": 56 }
   step
  bot hands a=4 t=20s lv=0 room=L0R00 seen=2 hp=100 deaths=0 ms=279264 { "mount": 5702, "refresh": 1439, "flood": 239, "tick": 28, "ticks": 75 }
   step
   task point trap:trap0 path=15
  bot hands a=5 t=23s lv=0 room=L0R00 seen=2 hp=85 deaths=0 ms=279340 { "mount": 5702, "refresh": 1439, "flood": 294, "tick": 28, "ticks": 88 }
   step
   task point secret:sec1 path=3
  bot hands a=6 t=31s lv=0 room=L0R00 seen=2 hp=85 deaths=0 ms=279421 { "mount": 5702, "refresh": 1439, "flood": 345, "tick": 30, "ticks": 121 }
   step
   task s clue:clue:sec1:tell path=1
  bot hands a=7 t=37s lv=0 room=L0R00 seen=2 hp=85 deaths=0 ms=280940 { "mount": 5702, "refresh": 2859, "flood": 427, "tick": 30, "ticks": 146 }
   step
  bot hands a=8 t=44s lv=0 room=L0R01 seen=3 hp=85 deaths=0 ms=281209 { "mount": 5702, "refresh": 2859, "flood": 680, "tick": 30, "ticks": 170 }
   step
   task point reward:1 path=49
  bot hands a=9 t=51s lv=0 room=L0R01 seen=3 hp=85 deaths=0 ms=282030 { "mount": 5702, "refresh": 2859, "flood": 766, "tick": 30, "ticks": 196 }
   step
  bot hands a=10 t=61s lv=0 room=L0R03 seen=4 hp=85 deaths=0 ms=282311 { "mount": 5702, "refresh": 2859, "flood": 1026, "tick": 30, "ticks": 232 }
   step
   task s lore:lore:0 path=1
  bot hands a=11 t=67s lv=0 room=L0R03 seen=4 hp=85 deaths=0 ms=282414 { "mount": 5702, "refresh": 2859, "flood": 1111, "tick": 30, "ticks": 257 }
   step
  bot hands a=12 t=73s lv=0 room=L0R04 seen=5 hp=85 deaths=0 ms=282695 { "mount": 5702, "refresh": 2859, "flood": 1377, "tick": 30, "ticks": 277 }
   step
   task s puzzle:pz2 path=18
  bot hands a=13 t=101s lv=0 room=L0R04 seen=5 hp=85 deaths=0 ms=283454 { "mount": 5702, "refresh": 2859, "flood": 1971, "tick": 31, "ticks": 389 }
   step
  bot hands a=14 t=115s lv=1 room=L1R00 seen=6 hp=85 deaths=0 ms=288757 { "mount": 7744, "refresh": 5643, "flood": 2406, "tick": 33, "ticks": 439 }
   step
   task s clue:clue:sec0:tell path=10
  bot hands a=15 t=122s lv=1 room=L1R00 seen=6 hp=85 deaths=0 ms=288795 { "mount": 7744, "refresh": 5643, "flood": 2414, "tick": 38, "ticks": 468 }
   step
   task s lore:lore:1 path=0
  bot hands a=16 t=128s lv=1 room=L1R00 seen=6 hp=85 deaths=0 ms=288825 { "mount": 7744, "refresh": 5643, "flood": 2422, "tick": 39, "ticks": 492 }
   step
   task point trap:trap1 path=30
  bot hands a=17 t=134s lv=1 room=L1R00 seen=6 hp=70 deaths=0 ms=288854 { "mount": 7744, "refresh": 5643, "flood": 2431, "tick": 39, "ticks": 512 }
   step
   task point secret:sec0 path=2
  bot hands a=18 t=142s lv=1 room=L1R00 seen=6 hp=70 deaths=0 ms=288894 { "mount": 7744, "refresh": 5643, "flood": 2439, "tick": 41, "ticks": 545 }
   step
  bot hands a=19 t=149s lv=1 room=L1R01 seen=7 hp=70 deaths=0 ms=289916 { "mount": 7744, "refresh": 6479, "flood": 2611, "tick": 41, "ticks": 569 }
   step
   task point reward:0 path=47
  bot hands a=20 t=156s lv=1 room=L1R01 seen=7 hp=70 deaths=0 ms=289982 { "mount": 7744, "refresh": 6479, "flood": 2660, "tick": 41, "ticks": 595 }
   step
  bot hands a=21 t=164s lv=2 room=L2R00 seen=8 hp=70 deaths=0 ms=292393 { "mount": 9350, "refresh": 7066, "flood": 2849, "tick": 42, "ticks": 624 }
   step
   task s thing:pz0/clue0 path=13
  bot hands a=22 t=169s lv=2 room=L2R00 seen=8 hp=70 deaths=0 ms=292484 { "mount": 9350, "refresh": 7066, "flood": 2909, "tick": 46, "ticks": 642 }
   step
   task s lore:lore:2 path=13
  bot hands a=23 t=177s lv=2 room=L2R00 seen=8 hp=70 deaths=0 ms=292594 { "mount": 9350, "refresh": 7066, "flood": 2941, "tick": 102, "ticks": 673 }
   step
  bot hands a=24 t=183s lv=2 room=L2R01 seen=9 hp=70 deaths=0 ms=292707 { "mount": 9350, "refresh": 7066, "flood": 3036, "tick": 103, "ticks": 696 }
   step
  bot hands a=25 t=187s lv=2 room=L2R01 seen=9 hp=70 deaths=0 ms=292860 { "mount": 9350, "refresh": 7066, "flood": 3068, "tick": 105, "ticks": 710 }
   step
  bot hands a=26 t=196s lv=3 room=L3R00 seen=10 hp=70 deaths=0 ms=298368 { "mount": 13102, "refresh": 8710, "flood": 3149, "tick": 108, "ticks": 742 }
   step
   task s lore:lore:3 path=37
  bot hands a=27 t=206s lv=3 room=L3R00 seen=10 hp=70 deaths=0 ms=298560 { "mount": 13102, "refresh": 8710, "flood": 3219, "tick": 199, "ticks": 780 }
   step
  bot hands a=28 t=216s lv=3 room=L3R01 seen=11 hp=70 deaths=0 ms=298825 { "mount": 13102, "refresh": 8710, "flood": 3454, "tick": 205, "ticks": 814 }
   step
   task s own:star_glass path=11
  bot hands a=29 t=225s lv=3 room=L3R01 seen=11 hp=70 deaths=0 ms=298930 { "mount": 13102, "refresh": 8710, "flood": 3526, "tick": 205, "ticks": 850 }
   step
   task point reward:2 path=40
  bot hands a=30 t=231s lv=3 room=L3R01 seen=11 hp=70 deaths=0 ms=299018 { "mount": 13102, "refresh": 8710, "flood": 3598, "tick": 205, "ticks": 873 }
   step
   task s puzzle:pz0 path=10
  bot hands a=31 t=244s lv=3 room=L3R01 seen=11 hp=70 deaths=0 ms=299234 { "mount": 13102, "refresh": 8710, "flood": 3742, "tick": 231, "ticks": 925 }
   step
   task point reward:2 path=29
  bot hands a=32 t=249s lv=3 room=L3R01 seen=11 hp=70 deaths=0 ms=300619 { "mount": 13102, "refresh": 10001, "flood": 3814, "tick": 232, "ticks": 943 }
   step
  bot hands a=33 t=257s lv=4 room=L4R00 seen=12 hp=70 deaths=0 ms=304846 { "mount": 16195, "refresh": 10804, "flood": 4107, "tick": 238, "ticks": 972 }
   step
  bot hands a=34 t=268s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=305012 { "mount": 16195, "refresh": 10804, "flood": 4254, "tick": 241, "ticks": 1008 }
   step
   task s lore:lore:4 path=30
  bot hands a=35 t=277s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=305082 { "mount": 16195, "refresh": 10804, "flood": 4303, "tick": 241, "ticks": 1045 }
   step
   task point key:lock0 path=17
  bot hands a=36 t=281s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=305139 { "mount": 16195, "refresh": 10804, "flood": 4351, "tick": 241, "ticks": 1060 }
   step
   task s clue:clue:cache:4:L4R01:scrapes path=91
  bot hands a=37 t=297s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=305217 { "mount": 16195, "refresh": 10804, "flood": 4402, "tick": 241, "ticks": 1119 }
   step
   task s puzzle:pz1 path=6
  bot hands a=38 t=304s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=305296 { "mount": 16195, "refresh": 10804, "flood": 4450, "tick": 264, "ticks": 1146 }
   step
  bot hands a=39 t=304s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=305399 { "mount": 16195, "refresh": 10804, "flood": 4550, "tick": 264, "ticks": 1146 }
   step
   task s puzzle:pz1 path=0
  bot hands a=40 t=310s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=305477 { "mount": 16195, "refresh": 10804, "flood": 4598, "tick": 288, "ticks": 1170 }
   step
  bot hands a=41 t=326s lv=5 room=L5R00 seen=14 hp=70 deaths=0 ms=308665 { "mount": 18590, "refresh": 11344, "flood": 4810, "tick": 288, "ticks": 1229 }
   step
   task s thing:pz1/key0 path=12
  bot hands a=42 t=331s lv=5 room=L5R00 seen=14 hp=70 deaths=0 ms=308720 { "mount": 18590, "refresh": 11344, "flood": 4840, "tick": 293, "ticks": 1248 }
   step
  bot hands a=43 t=335s lv=4 room=L4R00 seen=14 hp=70 deaths=0 ms=313085 { "mount": 22082, "refresh": 12142, "flood": 4896, "tick": 294, "ticks": 1263 }
   step
   task s puzzle:pz1 path=137
  bot hands a=44 t=360s lv=4 room=L4R01 seen=14 hp=70 deaths=0 ms=313262 { "mount": 22082, "refresh": 12142, "flood": 4994, "tick": 312, "ticks": 1353 }
   step
   task point key:lock0 path=87
  bot hands a=45 t=371s lv=4 room=L4R01 seen=14 hp=70 deaths=0 ms=314140 { "mount": 22082, "refresh": 12944, "flood": 5046, "tick": 312, "ticks": 1395 }
   step
  bot hands a=46 t=380s lv=3 room=L3R00 seen=14 hp=70 deaths=0 ms=317964 { "mount": 24868, "refresh": 13755, "flood": 5242, "tick": 312, "ticks": 1426 }
   step
  bot hands a=47 t=385s lv=2 room=L2R00 seen=14 hp=70 deaths=0 ms=321404 { "mount": 27508, "refresh": 14332, "flood": 5435, "tick": 313, "ticks": 1446 }
   step
  bot hands a=48 t=391s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=324551 { "mount": 29682, "refresh": 15161, "flood": 5555, "tick": 315, "ticks": 1465 }
   step
  bot hands a=49 t=396s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=333799 { "mount": 37086, "refresh": 16775, "flood": 5760, "tick": 317, "ticks": 1484 }
   step
  bot hands a=50 t=398s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=337900 { "mount": 39909, "refresh": 17669, "flood": 6118, "tick": 318, "ticks": 1493 }
   step
  bot hands a=51 t=400s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=345689 { "mount": 45990, "refresh": 19147, "flood": 6319, "tick": 328, "ticks": 1502 }
   step
  bot hands a=52 t=402s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=349644 { "mount": 48375, "refresh": 20132, "flood": 6869, "tick": 329, "ticks": 1511 }
   step
  bot hands a=53 t=404s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=357535 { "mount": 54079, "refresh": 22090, "flood": 7073, "tick": 330, "ticks": 1520 }
   step
  bot hands a=54 t=406s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=361609 { "mount": 56485, "refresh": 23158, "flood": 7641, "tick": 331, "ticks": 1529 }
   step
  bot hands a=55 t=408s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=371367 { "mount": 63642, "refresh": 25527, "flood": 7846, "tick": 332, "ticks": 1538 }
   step
  bot hands a=56 t=410s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=375168 { "mount": 65941, "refresh": 26442, "flood": 8397, "tick": 335, "ticks": 1547 }
   step
  bot hands a=57 t=412s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=383386 { "mount": 72444, "refresh": 27941, "flood": 8589, "tick": 337, "ticks": 1556 }
   step
  bot hands a=58 t=414s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=387380 { "mount": 75146, "refresh": 28758, "flood": 9038, "tick": 338, "ticks": 1565 }
   step
  bot hands a=59 t=416s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=396365 { "mount": 81246, "refresh": 31418, "flood": 9231, "tick": 339, "ticks": 1574 }
   step
  bot hands a=60 t=418s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=400431 { "mount": 83728, "refresh": 32324, "flood": 9874, "tick": 340, "ticks": 1583 }
   step
  bot hands a=61 t=420s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=408756 { "mount": 90394, "refresh": 33770, "flood": 10062, "tick": 341, "ticks": 1592 }
   step
  bot hands a=62 t=422s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=412741 { "mount": 92510, "refresh": 35209, "flood": 10461, "tick": 342, "ticks": 1601 }
   step
  bot hands a=63 t=424s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=420317 { "mount": 98059, "refresh": 36796, "flood": 10863, "tick": 352, "ticks": 1610 }
   step
  bot hands a=64 t=427s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=424172 { "mount": 100601, "refresh": 37726, "flood": 11220, "tick": 353, "ticks": 1619 }
   step
  bot hands a=65 t=429s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=437307 { "mount": 110384, "refresh": 40746, "flood": 11502, "tick": 373, "ticks": 1628 }
   step
  bot hands a=66 t=431s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=442557 { "mount": 113559, "refresh": 42168, "flood": 12100, "tick": 387, "ticks": 1637 }
   step
  bot hands a=67 t=433s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=454357 { "mount": 122358, "refresh": 44698, "flood": 12519, "tick": 399, "ticks": 1646 }
   step
  bot hands a=68 t=435s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=459301 { "mount": 125319, "refresh": 46117, "flood": 13029, "tick": 408, "ticks": 1655 }
   step
  bot hands a=69 t=437s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=469507 { "mount": 132892, "refresh": 48410, "flood": 13334, "tick": 419, "ticks": 1664 }
   step
  bot hands a=70 t=439s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=474709 { "mount": 136483, "refresh": 49604, "flood": 13726, "tick": 420, "ticks": 1673 }
   step
  bot hands a=71 t=441s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=487199 { "mount": 145629, "refresh": 52717, "flood": 13917, "tick": 422, "ticks": 1682 }
   step
  bot hands a=72 t=443s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=492395 { "mount": 147853, "refresh": 55266, "flood": 14303, "tick": 423, "ticks": 1691 }
   step
  bot hands a=73 t=445s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=501845 { "mount": 155024, "refresh": 56962, "flood": 14848, "tick": 433, "ticks": 1700 }
   step
  bot hands a=74 t=447s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=506889 { "mount": 158283, "refresh": 58299, "flood": 15265, "tick": 434, "ticks": 1709 }
   step
  bot hands a=75 t=449s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=516837 { "mount": 164709, "refresh": 61592, "flood": 15461, "tick": 443, "ticks": 1718 }
   step
  bot hands a=76 t=451s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=521695 { "mount": 167279, "refresh": 62734, "flood": 16554, "tick": 449, "ticks": 1727 }
   step
  bot hands a=77 t=453s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=529801 { "mount": 173401, "refresh": 64356, "flood": 16889, "tick": 450, "ticks": 1736 }
   step
  bot hands a=78 t=455s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=533534 { "mount": 175812, "refresh": 65245, "flood": 17293, "tick": 451, "ticks": 1745 }
   step
  bot hands a=79 t=457s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=540887 { "mount": 181497, "refresh": 66655, "flood": 17528, "tick": 452, "ticks": 1754 }
   step
  bot hands a=80 t=459s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=544617 { "mount": 184044, "refresh": 67461, "flood": 17880, "tick": 453, "ticks": 1763 }
   step
  bot hands a=81 t=461s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=553431 { "mount": 191186, "refresh": 68910, "flood": 18081, "tick": 454, "ticks": 1772 }
   step
  bot hands a=82 t=463s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=557002 { "mount": 193569, "refresh": 69721, "flood": 18433, "tick": 455, "ticks": 1781 }
   step
  bot hands a=83 t=465s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=566576 { "mount": 201053, "refresh": 71602, "flood": 18621, "tick": 456, "ticks": 1790 }
   step
  bot hands a=84 t=467s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=572157 { "mount": 204792, "refresh": 72813, "flood": 19218, "tick": 458, "ticks": 1799 }
   step
  bot hands a=85 t=469s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=583049 { "mount": 213230, "refresh": 74997, "flood": 19455, "tick": 467, "ticks": 1808 }
   step
  bot hands a=86 t=471s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=588483 { "mount": 217065, "refresh": 76036, "flood": 19973, "tick": 468, "ticks": 1817 }
   step
  bot hands a=87 t=473s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=596737 { "mount": 222822, "refresh": 78308, "flood": 20167, "tick": 469, "ticks": 1826 }
   step
  bot hands a=88 t=475s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=601082 { "mount": 225895, "refresh": 79131, "flood": 20592, "tick": 470, "ticks": 1835 }
   step
  bot hands a=89 t=477s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=607980 { "mount": 231154, "refresh": 80567, "flood": 20776, "tick": 471, "ticks": 1844 }
   step
  bot hands a=90 t=479s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=613263 { "mount": 234387, "refresh": 82231, "flood": 21124, "tick": 472, "ticks": 1853 }
   step
  bot hands a=91 t=481s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=623262 { "mount": 242213, "refresh": 83933, "flood": 21560, "tick": 477, "ticks": 1862 }
   step
  bot hands a=92 t=483s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=628976 { "mount": 246130, "refresh": 85178, "flood": 22078, "tick": 478, "ticks": 1871 }
   step
  bot hands a=93 t=485s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=639743 { "mount": 254953, "refresh": 86851, "flood": 22318, "tick": 479, "ticks": 1880 }
   step
  bot hands a=94 t=487s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=643482 { "mount": 257290, "refresh": 87784, "flood": 22758, "tick": 481, "ticks": 1889 }
   step
  bot hands a=95 t=489s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=651655 { "mount": 263448, "refresh": 89558, "flood": 22976, "tick": 482, "ticks": 1898 }
   step
  bot hands a=96 t=491s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=656995 { "mount": 267583, "refresh": 90355, "flood": 23333, "tick": 498, "ticks": 1907 }
   step
  bot hands a=97 t=493s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=664474 { "mount": 273327, "refresh": 91856, "flood": 23535, "tick": 506, "ticks": 1916 }
   step
  bot hands a=98 t=496s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=668235 { "mount": 275739, "refresh": 92827, "flood": 23889, "tick": 507, "ticks": 1925 }
   step
  bot hands a=99 t=498s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=676282 { "mount": 281820, "refresh": 94485, "flood": 24165, "tick": 516, "ticks": 1934 }
   step
    ended stuck; refused: L3 reward:2 (the_mechanism_holds_it) from L3R01
      refused: L4 key:lock0 (the_mechanism_holds_it) from L4R01
      not seen: L5 L5R01 (boss)
      lock lock0 kind=key open=false key=true
      levels seen [0, 1, 2, 3, 4, 5]; reached points ["reward:1", "secret:sec1", "set_piece:L0R03", "trap:trap0"]
      at level 0: grid rooms ["L0R01", "L0R00", "L0R02", "L0R03", "L0R04"]; peeked []; reached links ["K00", "K01", "K06"]; links ["K00->{  }", "K01->{ &\"level\": 1, &\"room\": \"L1R00\", &\"link\": \"K01\" }", "K06->{  }"]
      plan links ["K00:-1->0 surface", "K01:0->1 spiral", "K02:1->2 spiral", "K03:2->3 spiral", "K04:3->4 spiral", "K05:4->5 spiral", "K06:5->0 rope"]
  [FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 8 min -- ["lock lock0", "never in L5R01"] [] (404936 ms)
SUMMARY: 20/21 PASS, 1 FAIL
```

**Taken by GT8, 17:39 UTC: s1_site_12, then any other place red on 8858bd92.** What is not named here is not mine.

**FIRST ANSWER, 17:50 UTC: he gets further than on 8858bd92, but goes round in a ring.** He now takes pz1/key0 on level 5 (L5R00), brings it to pz1 (L4R01) and then walks to key:lock0. After that he climbs from level 4 to level 0 and from step 49 on goes between L0R00 and L1R00 without end (over 30 changes so far, the boss room L5R01 not seen, 14 rooms seen). The steps:
```
  bot hands a=37 t=297s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=305217 { "mount": 16195, "refresh"
   task s puzzle:pz1 path=6
  bot hands a=38 t=304s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=305296 { "mount": 16195, "refresh"
  bot hands a=39 t=304s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=305399 { "mount": 16195, "refresh"
   task s puzzle:pz1 path=0
  bot hands a=40 t=310s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=305477 { "mount": 16195, "refresh"
  bot hands a=41 t=326s lv=5 room=L5R00 seen=14 hp=70 deaths=0 ms=308665 { "mount": 18590, "refresh"
   task s thing:pz1/key0 path=12
  bot hands a=42 t=331s lv=5 room=L5R00 seen=14 hp=70 deaths=0 ms=308720 { "mount": 18590, "refresh"
  bot hands a=43 t=335s lv=4 room=L4R00 seen=14 hp=70 deaths=0 ms=313085 { "mount": 22082, "refresh"
   task s puzzle:pz1 path=137
  bot hands a=44 t=360s lv=4 room=L4R01 seen=14 hp=70 deaths=0 ms=313262 { "mount": 22082, "refresh"
   task point key:lock0 path=87
  bot hands a=45 t=371s lv=4 room=L4R01 seen=14 hp=70 deaths=0 ms=314140 { "mount": 22082, "refresh"
  bot hands a=46 t=380s lv=3 room=L3R00 seen=14 hp=70 deaths=0 ms=317964 { "mount": 24868, "refresh"
  bot hands a=47 t=385s lv=2 room=L2R00 seen=14 hp=70 deaths=0 ms=321404 { "mount": 27508, "refresh"
  bot hands a=48 t=391s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=324551 { "mount": 29682, "refresh"
  bot hands a=49 t=396s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=333799 { "mount": 37086, "refresh"
  bot hands a=50 t=398s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=337900 { "mount": 39909, "refresh"
  bot hands a=51 t=400s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=345689 { "mount": 45990, "refresh"
  bot hands a=52 t=402s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=349644 { "mount": 48375, "refresh"
  bot hands a=53 t=404s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=357535 { "mount": 54079, "refresh"
  bot hands a=54 t=406s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=361609 { "mount": 56485, "refresh"
  bot hands a=55 t=408s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=371367 { "mount": 63642, "refresh"
  bot hands a=56 t=410s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=375168 { "mount": 65941, "refresh"
```

**FINAL: still red, 20/21, and it ends in the same words as on f35150f8 and 8858bd92:** `lock lock0 kind=key open=false key=true`, L5R01 never entered. So he HAS the key at the end (key=true; the two `refused` lines are from his first tries). He does not go down with it to the door: from level 4 he climbs to level 0 and changes between L0R00 and L1R00 until his steps are used up (step 99). By these lines it looks like the bot's choice of way, not a shut door; I have not proved that. The last 60 lines whole:
```
   step
  bot hands a=75 t=449s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=516837 { "mount": 164709, "refresh": 61592, "flood": 15461, "tick": 443, "ticks": 1718 }
   step
  bot hands a=76 t=451s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=521695 { "mount": 167279, "refresh": 62734, "flood": 16554, "tick": 449, "ticks": 1727 }
   step
  bot hands a=77 t=453s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=529801 { "mount": 173401, "refresh": 64356, "flood": 16889, "tick": 450, "ticks": 1736 }
   step
  bot hands a=78 t=455s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=533534 { "mount": 175812, "refresh": 65245, "flood": 17293, "tick": 451, "ticks": 1745 }
   step
  bot hands a=79 t=457s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=540887 { "mount": 181497, "refresh": 66655, "flood": 17528, "tick": 452, "ticks": 1754 }
   step
  bot hands a=80 t=459s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=544617 { "mount": 184044, "refresh": 67461, "flood": 17880, "tick": 453, "ticks": 1763 }
   step
  bot hands a=81 t=461s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=553431 { "mount": 191186, "refresh": 68910, "flood": 18081, "tick": 454, "ticks": 1772 }
   step
  bot hands a=82 t=463s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=557002 { "mount": 193569, "refresh": 69721, "flood": 18433, "tick": 455, "ticks": 1781 }
   step
  bot hands a=83 t=465s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=566576 { "mount": 201053, "refresh": 71602, "flood": 18621, "tick": 456, "ticks": 1790 }
   step
  bot hands a=84 t=467s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=572157 { "mount": 204792, "refresh": 72813, "flood": 19218, "tick": 458, "ticks": 1799 }
   step
  bot hands a=85 t=469s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=583049 { "mount": 213230, "refresh": 74997, "flood": 19455, "tick": 467, "ticks": 1808 }
   step
  bot hands a=86 t=471s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=588483 { "mount": 217065, "refresh": 76036, "flood": 19973, "tick": 468, "ticks": 1817 }
   step
  bot hands a=87 t=473s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=596737 { "mount": 222822, "refresh": 78308, "flood": 20167, "tick": 469, "ticks": 1826 }
   step
  bot hands a=88 t=475s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=601082 { "mount": 225895, "refresh": 79131, "flood": 20592, "tick": 470, "ticks": 1835 }
   step
  bot hands a=89 t=477s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=607980 { "mount": 231154, "refresh": 80567, "flood": 20776, "tick": 471, "ticks": 1844 }
   step
  bot hands a=90 t=479s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=613263 { "mount": 234387, "refresh": 82231, "flood": 21124, "tick": 472, "ticks": 1853 }
   step
  bot hands a=91 t=481s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=623262 { "mount": 242213, "refresh": 83933, "flood": 21560, "tick": 477, "ticks": 1862 }
   step
  bot hands a=92 t=483s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=628976 { "mount": 246130, "refresh": 85178, "flood": 22078, "tick": 478, "ticks": 1871 }
   step
  bot hands a=93 t=485s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=639743 { "mount": 254953, "refresh": 86851, "flood": 22318, "tick": 479, "ticks": 1880 }
   step
  bot hands a=94 t=487s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=643482 { "mount": 257290, "refresh": 87784, "flood": 22758, "tick": 481, "ticks": 1889 }
   step
  bot hands a=95 t=489s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=651655 { "mount": 263448, "refresh": 89558, "flood": 22976, "tick": 482, "ticks": 1898 }
   step
  bot hands a=96 t=491s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=656995 { "mount": 267583, "refresh": 90355, "flood": 23333, "tick": 498, "ticks": 1907 }
   step
  bot hands a=97 t=493s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=664474 { "mount": 273327, "refresh": 91856, "flood": 23535, "tick": 506, "ticks": 1916 }
   step
  bot hands a=98 t=496s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=668235 { "mount": 275739, "refresh": 92827, "flood": 23889, "tick": 507, "ticks": 1925 }
   step
  bot hands a=99 t=498s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=676282 { "mount": 281820, "refresh": 94485, "flood": 24165, "tick": 516, "ticks": 1934 }
   step
    ended stuck; refused: L3 reward:2 (the_mechanism_holds_it) from L3R01
      refused: L4 key:lock0 (the_mechanism_holds_it) from L4R01
      not seen: L5 L5R01 (boss)
      lock lock0 kind=key open=false key=true
      levels seen [0, 1, 2, 3, 4, 5]; reached points ["reward:1", "secret:sec1", "set_piece:L0R03", "trap:trap0"]
      at level 0: grid rooms ["L0R01", "L0R00", "L0R02", "L0R03", "L0R04"]; peeked []; reached links ["K00", "K01", "K06"]; links ["K00->{  }", "K01->{ &\"level\": 1, &\"room\": \"L1R00\", &\"link\": \"K01\" }", "K06->{  }"]
      plan links ["K00:-1->0 surface", "K01:0->1 spiral", "K02:1->2 spiral", "K03:2->3 spiral", "K04:3->4 spiral", "K05:4->5 spiral", "K06:5->0 rope"]
  [FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 8 min -- ["lock lock0", "never in L5R01"] [] (404936 ms)
SUMMARY: 20/21 PASS, 1 FAIL
```
Of the other parts of 1225_165552 none was red for a place here: s8_ to s12_ are green on 8858bd92, and GT5 and GT6 have only s1_site_12 and the known PH1.

