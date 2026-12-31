# Result 1231_223212_creatures-p4_gt3 (FINAL, 22:42 UTC, by GT3)
- branch: claude/prod-creatures-measure @ fd93a3b12; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Runs on fd93a3b12, the branch's newer commit; test_probe_knock.gd itself is the same there.

**Every FAIL MEASURE line, uncut:**

```
FAIL MEASURE AS FILMED: a=1.00 raised 1.2 m from the hero, wakes at 15.0 m, strips 1, pref default false
FAIL MEASURE AS FILMED 0.0 s: idle awake=false target=-1 down=false grace=false hp=100, 1.2 m from him, 28.0 m from the door
FAIL MEASURE AS FILMED 0.1 s STRIP { "seq": 1, "slot": 0, "cue_name": &"bird_alarm_1", "text": "[A bird starts up, and then nothing sings]", "bus": &"SFX", "is_dialogue": false }
FAIL MEASURE AS FILMED 0.1 s WARNED sign, 1.2 m from the hero
FAIL MEASURE AS FILMED 0.1 s: idle awake=true target=-1 down=false grace=false hp=100, 1.3 m from him, 28.0 m from the door
FAIL MEASURE AS FILMED 0.9 s: telegraph awake=true target=0 down=false grace=false hp=100, 1.5 m from him, 28.1 m from the door
FAIL MEASURE AS FILMED 1.7 s: attack awake=true target=0 down=false grace=false hp=74, 1.5 m from him, 28.1 m from the door
FAIL MEASURE AS FILMED 2.7 s: telegraph awake=true target=0 down=false grace=false hp=74, 1.7 m from him, 28.1 m from the door
FAIL MEASURE AS FILMED 3.5 s: attack awake=true target=0 down=false grace=false hp=49, 1.7 m from him, 28.1 m from the door
FAIL MEASURE AS FILMED 4.5 s: telegraph awake=true target=0 down=false grace=false hp=49, 1.8 m from him, 28.1 m from the door
FAIL MEASURE AS FILMED 5.3 s: attack awake=true target=0 down=false grace=false hp=24, 1.8 m from him, 28.1 m from the door
FAIL MEASURE AS FILMED 6.3 s: stalk awake=true target=0 down=false grace=false hp=24, 1.8 m from him, 28.0 m from the door
FAIL MEASURE AS FILMED 6.4 s: telegraph awake=true target=0 down=false grace=false hp=24, 1.8 m from him, 28.0 m from the door
FAIL MEASURE AS FILMED 7.2 s: attack awake=true target=0 down=true grace=false hp=0, 1.8 m from him, 28.0 m from the door
FAIL MEASURE AS FILMED 8.1 s: attack awake=false target=0 down=true grace=false hp=0, 2.0 m from him, 28.0 m from the door
FAIL MEASURE AS FILMED 9.9 s STRIP { "seq": 2, "slot": 0, "cue_name": &"rain_open", "text": "[Rain falls steadily overhead]", "bus": &"Ambience", "is_dialogue": false }
FAIL MEASURE AS FILMED 9.9 s: idle awake=false target=-1 down=false grace=true hp=50, 94.5 m from him, 28.0 m from the door
FAIL MEASURE AS FILMED 13.6 s WARNED dog, 118.3 m from the hero
FAIL MEASURE AS FILMED 18.0 s: idle awake=false target=-1 down=false grace=false hp=50, 99.7 m from him, 21.6 m from the door
FAIL MEASURE AS FILMED 29.7 s STRIP { "seq": 3, "slot": 0, "cue_name": &"bark_ambient", "text": "Lyra Fenwick: The washing! Get it in!", "bus": &"Voice", "is_dialogue": false }
FAIL MEASURE AS FILMED 40.5 s WARNED dog, 103.2 m from the hero
FAIL MEASURE AS FILMED 41.6 s WARNED knock, 117.9 m from the hero
FAIL MEASURE AS FILMED 68.9 s STRIP { "seq": 4, "slot": 0, "cue_name": &"bark_ambient", "text": "Lyra: Sundays I only nod. People like me better.", "bus": &"Voice", "is_dialogue": false }
FAIL MEASURE AS FILMED 73.9 s WARNED knock, 104.0 m from the hero
FAIL MEASURE AS FILMED 74.7 s STRIP { "seq": 5, "slot": 0, "cue_name": &"cat_meow_1", "text": "[A cat mews]", "bus": &"SFX", "is_dialogue": false }
FAIL MEASURE AS FILMED said: ["sign 1 m \'A bird starts up, and then nothing sings\'", "notice 2 m \'\'", "windup 2 m \'\'", "windup 2 m \'\'", "windup 2 m \'\'", "windup 2 m \'\'"]
FAIL MEASURE WELL AWAY: a=1.00 raised 36.5 m from the hero, wakes at 15.0 m, strips 1, pref default false
FAIL MEASURE WELL AWAY 0.0 s: idle awake=false target=-1 down=false grace=false hp=100, 36.5 m from him, 28.2 m from the door
FAIL MEASURE WELL AWAY 5.5 s WARNED dog, 22.8 m from the hero
FAIL MEASURE WELL AWAY 32.6 s STRIP { "seq": 6, "slot": 0, "cue_name": &"dog_whine_1", "text": "[A dog whines, and goes quiet]", "bus": &"SFX", "is_dialogue": false }
FAIL MEASURE WELL AWAY 32.6 s WARNED dog, 42.5 m from the hero
FAIL MEASURE WELL AWAY 33.7 s WARNED knock, 22.1 m from the hero
FAIL MEASURE WELL AWAY 66.0 s STRIP { "seq": 7, "slot": 0, "cue_name": &"pe_door_knock_1", "text": "[One knock at a door]", "bus": &"SFX", "is_dialogue": false }
FAIL MEASURE WELL AWAY 66.0 s WARNED knock, 41.2 m from the hero
FAIL MEASURE WELL AWAY said: ["dog 23 m \'\'", "dog 42 m \'A dog whines, and goes quiet\'", "knock 22 m \'\'", "knock 41 m \'One knock at a door\'"]
SUMMARY: probe done
```

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_probe_knock

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_probe_knock | PASS | 208 | 5.0 | 1 |
