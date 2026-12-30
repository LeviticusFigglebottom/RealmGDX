# Result 1230_idle_z-r29-tip-48c5fc53_gt10 (part, 2 to come, by GT10)
- branch: claude/cloud-z-r29 @ 48c5fc53; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 0 red at the first run, 2 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Nobody asked for this; any request goes before it.** On the tip of claude/cloud-z-r29, 48c5fc5382, for the open questions of STATUS_Z and the lead (13:48 UTC): **test_struck_people five times** (is SP2b chance?), **test_sleep_frame four times** (SF1, SF1b: seed and hashes), test_every_script_loads once. When the kneeler is joined, a request for that tip goes before all of this.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 48c5fc53 | pass | 104 | 3.2 | 0 |
| test_struck_people (probe_1) | 48c5fc53 | pass | 154 | 4.5 | 0 |
| test_struck_people (probe_2) | 48c5fc53 | pass | 165 | 4.6 | 0 |
| test_struck_people (probe_3) | 48c5fc53 | pass | 162 | 4.6 | 0 |
| test_struck_people (probe_4) | 48c5fc53 | pass | 156 | 4.7 | 0 |
| test_struck_people (probe_5) | 48c5fc53 | pass | 166 | 4.7 | 0 |
| test_sleep_frame (probe_1) | 48c5fc53 | **FAIL** rc=1 | 263 | 4.9 | 0 |
| test_sleep_frame (probe_2) | 48c5fc53 | **FAIL** rc=1 | 257 | 4.8 | 0 |

test_struck_people (probe_1) @ 48c5fc53, lines asked for:
```
PASS SP2 the second blow lands and is an Assault  [[0.45652173913043, 1]]
PASS SP2 the timid run home  [["home", "on_foot"]]
PASS SP2 nobody asks them for a talk now  []
PASS SP2 and they get away on their own feet  [5.35580635070801]
PASS SP2 the bold strike back; one Assault a quarrel  [["Orin Hartley", 1]]
PASS SP2b caught up with and struck again, they give up  [["Odile Vane", true, "begs", "No more! Please!"]]
PASS SP2b let be, they run on home  [["home", "on_foot"]]
```

test_struck_people (probe_2) @ 48c5fc53, lines asked for:
```
PASS SP2 the second blow lands and is an Assault  [[0.45652173913043, 1]]
PASS SP2 the timid run home  [["home", "on_foot"]]
PASS SP2 nobody asks them for a talk now  []
PASS SP2 and they get away on their own feet  [4.43558645248413]
PASS SP2 the bold strike back; one Assault a quarrel  [["Orin Hartley", 1]]
PASS SP2b caught up with and struck again, they give up  [["Odile Vane", true, "begs", "I give up! Let me be!"]]
PASS SP2b let be, they run on home  [["home", "on_foot"]]
```

test_struck_people (probe_3) @ 48c5fc53, lines asked for:
```
PASS SP2 the second blow lands and is an Assault  [[0.45652173913043, 1]]
PASS SP2 the timid run home  [["home", "on_foot"]]
PASS SP2 nobody asks them for a talk now  []
PASS SP2 and they get away on their own feet  [6.3367018699646]
PASS SP2 the bold strike back; one Assault a quarrel  [["Orin Hartley", 1]]
PASS SP2b caught up with and struck again, they give up  [["Odile Vane", true, "begs", "No more! Please!"]]
PASS SP2b let be, they run on home  [["home", "on_foot"]]
```

test_struck_people (probe_4) @ 48c5fc53, lines asked for:
```
PASS SP2 the second blow lands and is an Assault  [[0.45652173913043, 1]]
PASS SP2 the timid run home  [["home", "on_foot"]]
PASS SP2 nobody asks them for a talk now  []
PASS SP2 and they get away on their own feet  [6.96542310714722]
PASS SP2 the bold strike back; one Assault a quarrel  [["Orin Hartley", 1]]
PASS SP2b caught up with and struck again, they give up  [["Odile Vane", true, "begs", "I give up! Let me be!"]]
PASS SP2b let be, they run on home  [["home", "on_foot"]]
```

test_struck_people (probe_5) @ 48c5fc53, lines asked for:
```
PASS SP2 the second blow lands and is an Assault  [[0.45652173913043, 1]]
PASS SP2 the timid run home  [["home", "on_foot"]]
PASS SP2 nobody asks them for a talk now  []
PASS SP2 and they get away on their own feet  [4.33816432952881]
PASS SP2 the bold strike back; one Assault a quarrel  [["Orin Hartley", 1]]
PASS SP2b caught up with and struck again, they give up  [["Odile Vane", true, "begs", "No more! Please!"]]
PASS SP2b let be, they run on home  [["home", "on_foot"]]
```

**test_sleep_frame (probe_1)** @ 48c5fc53 (rc=1, 263 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
```

test_sleep_frame (probe_1) @ 48c5fc53, lines asked for:
```
PASS SF1 sleeps and a wait behind the card leave the world the single call leaves  [4 moves, last 0x467ae27a7a4bd623]
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
```

**test_sleep_frame (probe_2)** @ 48c5fc53 (rc=1, 257 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
```

test_sleep_frame (probe_2) @ 48c5fc53, lines asked for:
```
PASS SF1 sleeps and a wait behind the card leave the world the single call leaves  [4 moves, last 0x467ae27a7a4bd623]
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
```
