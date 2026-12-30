# Result 1230_180445_slopes-free6_gt4 (final)
- branch: claude/prod-slopes-falls; run on 577316d8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 3 pass, 2 not green; SCRIPT ERROR 0

**GT4 has all five on 577316d8e3.** Green: test_ledge (17 of 17), test_slip_out (0 fails), test_house_back (7 stair runs, 0 mantles). To come: test_falls_footing.

**test_work_free: 5 FAILED,** beside free5 (d2952a25bf, GT11b: 4 FAILED):

- **WF1, player: 4 of 9 notches, one fewer than on free5 (5 of 9).** The one that changed is the sixth: 1.80 there, 0.76 here. The other eight are the same to the third decimal.
- **WF1, townsman: 8 of 9, red** (notch 1, way 2). New since free5: the four red there were the player and the three dungeons.
- **WF3 crypt, barrow and sewer: red as before, "0 times against its walls":** the suite finds no place to stand at a wall there, so nobody was tried. From the first room's middle most of its looks to the sides see "nothing"; the row asks for more than 60 places. That reads as the suite's own finding of walls, not a climb.
- Green: WF2 for both, WF3 the village and the falls' cliff (90 times each), the planted ones. 0 SCRIPT ERROR; 1298 s with two games beside.

```
FAIL WF1 a player gets out of 4 of 9 notches [8.89585113525391, 0.31512469053268, 1.48150730133057, 8.50235939025879, 0.31532192230225, 0.75990724563599, 8.49465560913086, 0.31523513793945, 0.71631997823715]; planted, without it 6 of them hold him
ok   WF1 planted: without it a player is held
FAIL-LIST a player notch 0 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 1 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 1 way 2: (-0.25, 0.2, -0.71) floor 14 wall 1 hangs 0.68 way 0 v (0.0, 1.3, -0.1)
FAIL-LIST a player notch 2 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 2 way 2: (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.62 way 0 v (0.0, -15.0, -2.5)
ok   WF2 a player gets out of a cleft whose lip is 7 m up no better by it: aside [0.31483459472656, 0.31652069091797, 0.71871608495712], highest [0.0, 0.0, 0.0]; without it [0.31483459472656, 0.31652069091797, 0.71621042490005], [0.0, 0.0, 0.0]
FAIL WF1 a townsman gets out of 8 of 9 notches [8.89585113525391, 8.48994827270508, 1.48150730133057, 8.50235939025879, 8.48995399475098, 0.75990724563599, 8.49465560913086, 8.48994445800781, 1.57460939884186]; planted, without it 3 of them hold him
ok   WF1 planted: without it a townsman is held
FAIL-LIST a townsman notch 1 way 2: (-0.25, 0.2, -0.71) floor 14 wall 1 hangs 0.68 way 0 v (0.0, 1.3, -0.1)
ok   WF2 a townsman gets out of a cleft whose lip is 7 m up no better by it: aside [11.0926647186279, 11.6760787963867, 0.71621042490005], highest [6.47423553466797, 7.43079376220703, 0.0]; without it [11.0926647186279, 11.6760787963867, 0.71621042490005], [6.47423553466797, 7.43079376220703, 0.0]
FAIL-LIST crypt: 10 rooms, 188952 corners of the body, volume (952, 128, 952), from the first room's middle (59.5, 3.0, 59.5) one sees [(59.5, 0.0, 59.5), (59.5, 16.0, 59.5), "nothing", "nothing", "nothing", "nothing"]
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL-LIST barrow: 8 rooms, 177600 corners of the body, volume (720, 128, 720), from the first room's middle (45.0, 5.0, 74.0) one sees [(45.0, 0.0, 74.0), (45.0, 16.0, 74.0), "nothing", "nothing", (45.0, 5.8, 90.0), "nothing"]
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL-LIST sewer: 8 rooms, 55284 corners of the body, volume (968, 128, 732), from the first room's middle (104.75, 3.0, 75.25) one sees [(104.75, 0.0, 75.25), (104.75, 16.0, 75.25), "nothing", (121.0, 3.8, 75.25), (104.75, 3.8, 91.5), "nothing"]
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
ok   WF3 the village: 90 times against its walls, nobody climbs one by it []
ok   WF3 planted: one of three is drawn up the wall, 1 told
ok   WF3 the falls' cliff: 90 times against its walls, nobody climbs one by it []
test_work_free: 5 FAILED
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ledge | - | PASS | 101 | 3.3 | 0 | - | 577316d8 |
| test_slip_out | --fixed-fps 60 | PASS | 427 | 3.0 | 0 | - | 577316d8 |
| test_work_free | --fixed-fps 60 | RED (exit 1) | 1298 | 4.7 | 0 | - | 577316d8 |
| test_house_back | --fixed-fps 60 | PASS | 87 | 3.3 | 0 | - | 577316d8 |
| test_falls_footing | - | RED (exit -15) | 333 | 4.6 | 0 | - | 577316d8 |

test_work_free, the failing lines:
```
FAIL WF1 a player gets out of 4 of 9 notches [8.89585113525391, 0.31512469053268, 1.48150730133057, 8.50235939025879, 0.31532192230225, 0.75990724563599, 8.49465560913086, 0.31523513793945, 0.71631997823715]; planted, without it 6 of them hold him
FAIL-LIST a player notch 0 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 1 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 1 way 2: (-0.25, 0.2, -0.71) floor 14 wall 1 hangs 0.68 way 0 v (0.0, 1.3, -0.1)
FAIL-LIST a player notch 2 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 2 way 2: (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.62 way 0 v (0.0, -15.0, -2.5)
FAIL WF1 a townsman gets out of 8 of 9 notches [8.89585113525391, 8.48994827270508, 1.48150730133057, 8.50235939025879, 8.48995399475098, 0.75990724563599, 8.49465560913086, 8.48994445800781, 1.57460939884186]; planted, without it 3 of them hold him
FAIL-LIST a townsman notch 1 way 2: (-0.25, 0.2, -0.71) floor 14 wall 1 hangs 0.68 way 0 v (0.0, 1.3, -0.1)
FAIL-LIST crypt: 10 rooms, 188952 corners of the body, volume (952, 128, 952), from the first room's middle (59.5, 3.0, 59.5) one sees [(59.5, 0.0, 59.5), (59.5, 16.0, 59.5), "nothing", "nothing", "nothing", "nothing"]
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL-LIST barrow: 8 rooms, 177600 corners of the body, volume (720, 128, 720), from the first room's middle (45.0, 5.0, 74.0) one sees [(45.0, 0.0, 74.0), (45.0, 16.0, 74.0), "nothing", "nothing", (45.0, 5.8, 90.0), "nothing"]
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL-LIST sewer: 8 rooms, 55284 corners of the body, volume (968, 128, 732), from the first room's middle (104.75, 3.0, 75.25) one sees [(104.75, 0.0, 75.25), (104.75, 16.0, 75.25), "nothing", (121.0, 3.8, 75.25), (104.75, 3.8, 91.5), "nothing"]
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
```

test_falls_footing, the failing lines:
```
FAIL-LIST (-95.5, 13.92101, -176.5) [(0.07, -0.12, 0.07) floor false, hangs 0.6 s, way [], air steps 0, touches ValleyTerrainCollision 53 deg ValleyTerrainCollision 53 deg ValleyTerrainCollision 53 deg ValleyTerrainCollision 53 deg ValleyTerrainCollision 53 deg ValleyTerrainCollision 53 deg] [(0.07, -0.12, 0.07) floor false, hangs 0.6 s, way [], air steps 0, touches ValleyTerrainCollision 53 deg ValleyTerrainCollision 53 deg ValleyTerrainCollision 53 deg ValleyTerrainCollision 53 deg ValleyTerrainCollision 53 deg ValleyTerrainCollision 53 deg] [(-0.01, 0.32, -0.21) floor false, hangs 0.0 s, wa
FAIL-LIST (-69.5, 11.24955, -174.75) [(0.0, 0.02, 0.0) floor false, hangs 0.6 s, way [], air steps 0, touches FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg] [(0.0, 0.02, 0.0) floor false, hangs 0.6 s, way [], air steps 0, touches FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg] [(0.0, 0.02, 0.0) floor false, hangs 0.6 s, way [], air steps 0, touches FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsR
```
