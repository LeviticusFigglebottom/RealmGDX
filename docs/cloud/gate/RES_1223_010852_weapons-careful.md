# Result 1223_010852_weapons-careful (final, GT4)
- branch: claude/pt-barrow-careful @ e046b6b4; Godot 4.8-beta5 Linux headless (no GPU), real time, own XDG_DATA_HOME; beside the two as they came: one long measurement; beside the mended two: up to two other jobs, once each other

**The driver runs, with one plain fault: `pt_lib.gd`'s KEYS has no "5" and no "6", so he pressed nothing and never bound or ate. With the two keys added both arms clear the barrow without going down.** The change is below; please take it over, the seven runs need it.

| run | alive | downs | bandages, food | below, s | whole run, s | casts (broken) | longest without a spell |
|---|---|---|---|---|---|---|---|
| staff, mended | 0 of 7 | 0 | 4, 1 | 85 | 164 | 13 (0) | 4.3 s |
| sword, mended | 0 of 7 | 0 | 4, 1 | 84 | 174 | - | - |
| staff, as it came | 0 of 7 | 3 | 0, 0 | 112 | 190 | 20 (1) | 3.0 s |
| sword, as it came | 1 of 7 | 10 | 0, 0 | 739 | 802 | - | - |

- One run each: this shows that the driver works, not what a careful beginner can expect.
- **Stuck: yes, once, in the sword run as it came.** With 13 health and one foe left he stood at (8182, -2) for seven fights of 75 s each, the full time limit, health 13 before and after. Below 35 % health he only steps back or waits; there seems to be no way out of that while the foe does not strike. With bandages he did not get there, but it can come again when the four are used up: let a fight without a blow on either side for, say, 20 s end.
- He casts, he binds, he is not caught standing back without end in the mended runs. No `room ...:` line was printed, no SCRIPT ERROR.
- `hurt_by "?"` is 14.1 in all four: the first spider's drop, before the first fight begins.

The change, in the scratch clone only:
```diff
diff --git a/game/tests/qa/pt2/pt_lib.gd b/game/tests/qa/pt2/pt_lib.gd
index d0579a9b7..1637e932a 100644
--- a/game/tests/qa/pt2/pt_lib.gd
+++ b/game/tests/qa/pt2/pt_lib.gd
@@ -510 +510 @@ const KEYS := {"E": KEY_E, "K": KEY_K, "J": KEY_J, "I": KEY_I, "M": KEY_M, "L":
-	"R": KEY_R, "V": KEY_V, "B": KEY_B, "C": KEY_C, "F": KEY_F, "X": KEY_X, "SPACE": KEY_SPACE, "ALT": KEY_ALT, "ENTER": KEY_ENTER, "EQUAL": KEY_EQUAL, "4": KEY_4, "SEMICOLON": KEY_SEMICOLON, "APOSTROPHE": KEY_APOSTROPHE, "F8": KEY_F8, "F11": KEY_F11, "BACKSLASH": KEY_BACKSLASH}
+	"R": KEY_R, "V": KEY_V, "B": KEY_B, "C": KEY_C, "F": KEY_F, "X": KEY_X, "SPACE": KEY_SPACE, "ALT": KEY_ALT, "ENTER": KEY_ENTER, "EQUAL": KEY_EQUAL, "4": KEY_4, "5": KEY_5, "6": KEY_6, "SEMICOLON": KEY_SEMICOLON, "APOSTROPHE": KEY_APOSTROPHE, "F8": KEY_F8, "F11": KEY_F11, "BACKSLASH": KEY_BACKSLASH}
```

Staff, mended: exit 0, 164 s in all
```
   in hand wpn.blunt.staff, bar ["Spell staff x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
    TOAST [d1 18:09 +9m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:09 +9m] You eat: heel of bread.
    TOAST [d1 18:13 +13m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:28 +28m] You bind your wounds with a roll of bandages.
CAREFUL {"alive":0,"arm":"staff","blows_with_staff":0,"broken":0,"casts":13,"downs":0,"downs_by":{},"errors":0,"fights":[{"down":false,"hp0":86,"hp1":68,"secs":3.0},{"down":false,"hp0":79,"hp1":61,"secs":2.6},{"down":false,"hp0":81,"hp1":23,"secs":12.2},{"down":false,"hp0":63,"hp1":63,"secs":2.5},{"down":false,"hp0":63,"hp1":63,"secs":5.6}],"foes":7,"given_up":0,"hurt_by":{"?":14.1,"Giant Spider":33.8,"Goblin":46.1},"left":16,"longest_without_s":4.3,"secs":84.612,"stood_back":909,"used":{"bandages":4,"food":1}}
```

Sword, mended: exit 0, 174 s in all
```
   in hand wpn.blade.arming, bar ["Iron arming sword x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
    TOAST [d1 18:09 +9m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:10 +10m] You eat: heel of bread.
    TOAST [d1 18:14 +14m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:27 +27m] You bind your wounds with a roll of bandages.
CAREFUL {"alive":0,"arm":"sword","blows_with_staff":0,"broken":0,"casts":0,"downs":0,"downs_by":{},"errors":0,"fights":[{"down":false,"hp0":86,"hp1":68,"secs":4.4},{"down":false,"hp0":78,"hp1":60,"secs":3.8},{"down":false,"hp0":100,"hp1":63,"secs":13.3},{"down":false,"hp0":83,"hp1":82,"secs":4.6},{"down":false,"hp0":82,"hp1":54,"secs":9.5}],"foes":7,"given_up":0,"hurt_by":{"?":14.1,"Giant Spider":23.7,"Goblin":51.4,"Skeleton":13.8},"left":0,"longest_without_s":0.0,"secs":84.216,"stood_back":140,"used":{"bandages":4,"food":1}}
```

Staff, as it came: exit 0, 190 s in all
```
   in hand wpn.blunt.staff, bar ["Spell staff x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
CAREFUL {"alive":0,"arm":"staff","blows_with_staff":1,"broken":1,"casts":20,"downs":3,"downs_by":{"Goblin":3},"errors":0,"fights":[{"down":false,"hp0":86,"hp1":68,"secs":3.0},{"down":false,"hp0":54,"hp1":36,"secs":3.1},{"down":true,"hp0":36,"hp1":0,"secs":10.7},{"down":false,"hp0":40,"hp1":28,"secs":2.5},{"down":false,"hp0":28,"hp1":28,"secs":2.6},{"down":false,"hp0":28,"hp1":28,"secs":5.6}],"foes":7,"given_up":0,"hurt_by":{"?":14.1,"Giant Spider":33.3,"Goblin":34.7},"left":19,"longest_without_s":3.0,"secs":111.899,"stood_back":1031,"used":{"bandages":0,"food":0}}
```

Sword, as it came: exit 0, 802 s in all
```
   in hand wpn.blade.arming, bar ["Iron arming sword x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
CAREFUL {"alive":1,"arm":"sword","blows_with_staff":0,"broken":0,"casts":0,"downs":10,"downs_by":{"Goblin":8,"Skeleton":2},"errors":0,"fights":[{"down":false,"hp0":86,"hp1":70,"secs":3.6},{"down":false,"hp0":56,"hp1":49,"secs":3.7},{"down":false,"hp0":49,"hp1":2,"secs":14.7},{"down":true,"hp0":2,"hp1":0,"secs":7.5},{"down":false,"hp0":9,"hp1":8,"secs":2.4},{"down":true,"hp0":8,"hp1":0,"secs":15.4},{"down":true,"hp0":40,"hp1":0,"secs":8.0},{"down":false,"hp0":40,"hp1":13,"secs":75.0},{"down":false,"hp0":13,"hp1":13,"secs":75.0},{"down":false,"hp0":13,"hp1":13,"secs":75.0},{"down":false,"hp0":13,"hp1":13,"secs":75.0},{"down":false,"hp0":13,"hp1":13,"secs":75.0},{"down":false,"hp0":13,"hp1":13,"secs":75.0},{"down":false,"hp0":13,"hp1":13,"secs":75.0}],"foes":7,"given_up":0,"hurt_by":{"?":14.1,"Giant Spider":20.3,"Goblin":64.9,"Skeleton":27.1},"left":0,"longest_without_s":0.0,"secs":738.584,"stood_back":1959,"used":{"bandages":0,"food":0}}
```
