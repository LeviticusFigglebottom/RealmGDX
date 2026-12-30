# Result 1230_idle_z-r29-tip-48c5fc53_gt10 (complete, by GT10)
- branch: claude/cloud-z-r29 @ 48c5fc53; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 suites green, 16 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 24

**Nobody asked for this; any request goes before it.** On the tip of claude/cloud-z-r29, 48c5fc5382, for the open questions of STATUS_Z and the lead (13:48 UTC): **test_struck_people five times** (is SP2b chance?), **test_sleep_frame four times** (SF1, SF1b: seed and hashes), test_every_script_loads once. When the kneeler is joined, a request for that tip goes before all of this.
- **test_struck_people: green five times of five**, SP2b with Odile Vane each time ("begs", true). With Z's green runs: the red on ca5d25eadb looks like chance.
- **test_every_script_loads: green.**
- **test_sleep_frame, SF1 and SF1b: the TEST's, nothing is lost in a sleep.** What parts, read from the texts and from Chronicle snapshots of both lives:
  - `road_life`: he heard of the same two travellers a minute earlier or later (`first`, `last`); the sky's minute runs on with real seconds. GT5 found the same.
  - `spell_craft`: one save has `{}`, the other the page with nothing on it (no casts, forms, schools).
  - **SF1, the Chronicle's hash: the road's weather.** ValleyWeRoads looks at the sky every quarter second and tells the Chronicle (`set_road_weather`) when it has changed. The test jumps to ten o'clock and asks for the wait to dusk right after; whether the look falls in between decides whether the Chronicle hears of ten o'clock's mud (it stays "since 2878381" or becomes "since 2879161"). Put at chosen moments: 0 to 0.75 s after the jump gives 0x467ae27a7a4bd623 (5 lives of 5), 1.0 to 3.25 s gives 0xc57438fe3d153018 (5 of 5). Of the 18 chunks of the snapshots only RWTH (road weather), JRNL and SCHD (the command and its counter) differ: no history, no person, no price. Fifteen idle seconds after the wait change nothing.
  - The third hash, 0xa4780baddcf317ef, came once in 14 ordinary runs here, and not in the 6 of them that kept snapshots. Very likely the same call a minute off; **that one I have not shown.**
  - In the game: whoever rests within that quarter second after a jump of hours leaves the Chronicle with the older road weather until he wakes. Small; one line (`ValleyWeRoads.of(host).tick()` before a passage begins) would close it.
  - **A cure for `game/tests/life/test_sleep_frame.gd`, tried four times: 15 of 15 three times; without it, one run of 14 was whole.** The planted fault SF2 still bites. For X or Z to take:
```
83c83,85
< 					out["%s/%s/%s" % [c["tag"], s[0], k]] = JSON.stringify(s[1][k], "", true).hash()
---
> 					var text := JSON.stringify(_same_to_the_minute(String(k), s[1][k]), "", true)
> 					DF._texts[text.hash()] = text
> 					out["%s/%s/%s" % [c["tag"], s[0], k]] = text.hash()
100a103
> 	ValleyWeRoads.of(v).tick()            # the Chronicle hears of this hour's roads now, not when the next look falls due (a quarter second)
350a354,370
> 
> 
> ## A section without what hangs on the sky's own minute, which runs on with real seconds after the wake (SF1 allows it three):
> ## when he heard of a traveller; and the craft's page before its first word is the same as no page.
> static func _same_to_the_minute(k: String, part: Variant) -> Variant:
> 	if not part is Dictionary:
> 		return part
> 	if k == "road_life":
> 		var out := (part as Dictionary).duplicate(true)
> 		for m: Dictionary in (out.get("met", {}) as Dictionary).values():
> 			m.erase("first")
> 			m.erase("last")
> 		return out
> 	if k == "spell_craft" and int(part.get("casts", 0)) == 0 and (part.get("forms", []) as Array).is_empty() and (part.get("schools", []) as Array).is_empty() \
> 			and int(part.get("licence_until", -1)) == -1 and not bool(part.get("warned", false)):
> 		return {}
> 	return part
```
  - **Not cured, and open: the fourth run had SF1 red by the PEOPLE's hash after the third night** (3382736733 against 4112562445, the same two values as in GT5's run 1 of RES_1230_133408_perf-sleepab; Chronicle, purse and tick the same). Seen once in some twenty runs here; what differs is not known. Whoever wants it: keep the text of `v.session.deeds.store.snapshot()` beside its hash.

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
| test_sleep_frame (probe_3) | 48c5fc53 | **FAIL** rc=1 | 253 | 4.9 | 0 |
| test_sleep_frame (probe_4) | 48c5fc53 | **FAIL** rc=1 | 263 | 4.9 | 0 |
| test_gt10_sleep (copy_1) | 48c5fc53 | **FAIL** rc=1 | 287 | 4.9 | 0 |
| test_gt10_sleep (copy_2) | 48c5fc53 | **FAIL** rc=1 | 289 | 4.9 | 0 |
| test_gt10_sleep (copy_3) | 48c5fc53 | (green so; no row for seen.py) | 283 | 4.7 | 0 |
| test_gt10_sleep (copy_4) | 48c5fc53 | **FAIL** rc=1 | 283 | 4.8 | 0 |
| test_gt10_sleep_snap (copy_1) | 48c5fc53 | **FAIL** rc=1 | 263 | 4.9 | 0 |
| test_gt10_sleep_snap (copy_2) | 48c5fc53 | **FAIL** rc=1 | 265 | 4.9 | 0 |
| test_gt10_sleep_snap (copy_3) | 48c5fc53 | **FAIL** rc=1 | 229 | 4.8 | 0 |
| test_gt10_sleep_snap (copy_4) | 48c5fc53 | **FAIL** rc=1 | 231 | 4.9 | 0 |
| test_gt10_sleep_snap (copy_5) | 48c5fc53 | **FAIL** rc=1 | 217 | 4.8 | 0 |
| test_gt10_sleep_snap (copy_6) | 48c5fc53 | **FAIL** rc=1 | 221 | 4.9 | 0 |
| test_gt10_sleep_idle (copy_1) | 48c5fc53 | **FAIL** rc=1 | 229 | 4.8 | 0 |
| test_gt10_sleep_phase (copy_1) | 48c5fc53 | **FAIL** rc=1 | 219 | 4.9 | 0 |
| test_gt10_sleep_phase2 (copy_1) | 48c5fc53 | **FAIL** rc=1 | 223 | 4.9 | 0 |
| test_gt10_sleep_phase3 (copy_1) | 48c5fc53 | **FAIL** rc=1 | 243 | 4.8 | 0 |
| test_gt10_sleep_phase4 (copy_1) | 48c5fc53 | **FAIL** rc=1 | 237 | 4.9 | 0 |
| test_gt10_sleep_phase5 (copy_1) | 48c5fc53 | **FAIL** rc=1 | 202 | 4.8 | 0 |
| test_gt10_sleep_cured (copy_1) | 48c5fc53 | (green so; no row for seen.py) | 223 | 4.9 | 0 |
| test_gt10_sleep_cured (copy_2) | 48c5fc53 | (green so; no row for seen.py) | 235 | 4.7 | 0 |
| test_gt10_sleep_cured (copy_3) | 48c5fc53 | (green so; no row for seen.py) | 247 | 4.8 | 0 |
| test_gt10_sleep_cured (copy_4) | 48c5fc53 | **FAIL** rc=1 | 255 | 4.8 | 0 |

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

**test_sleep_frame (probe_3)** @ 48c5fc53 (rc=1, 253 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
```

test_sleep_frame (probe_3) @ 48c5fc53, lines asked for:
```
PASS SF1 sleeps and a wait behind the card leave the world the single call leaves  [4 moves, last 0x467ae27a7a4bd623]
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
```

**test_sleep_frame (probe_4)** @ 48c5fc53 (rc=1, 263 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
```

test_sleep_frame (probe_4) @ 48c5fc53, lines asked for:
```
PASS SF1 sleeps and a wait behind the card leave the world the single call leaves  [4 moves, last 0x467ae27a7a4bd623]
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
```

**test_gt10_sleep (copy_1)** @ 48c5fc53 (rc=1, 287 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 122 ms, wait 177 ms]
```

**test_gt10_sleep (copy_2)** @ 48c5fc53 (rc=1, 289 s)
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [3: { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0xa4780baddcf317ef", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 105 ms, wait 53 ms]
```

**test_gt10_sleep (copy_4)** @ 48c5fc53 (rc=1, 283 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
```

**test_gt10_sleep_snap (copy_1)** @ 48c5fc53 (rc=1, 263 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/spell_craft]
```

**test_gt10_sleep_snap (copy_2)** @ 48c5fc53 (rc=1, 265 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
```

**test_gt10_sleep_snap (copy_3)** @ 48c5fc53 (rc=1, 229 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 112 ms, wait 43 ms]
```

**test_gt10_sleep_snap (copy_4)** @ 48c5fc53 (rc=1, 231 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
```

**test_gt10_sleep_snap (copy_5)** @ 48c5fc53 (rc=1, 217 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
```

**test_gt10_sleep_snap (copy_6)** @ 48c5fc53 (rc=1, 221 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
```

**test_gt10_sleep_idle (copy_1)** @ 48c5fc53 (rc=1, 229 s)
```
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 111 ms, wait 36 ms]
```

test_gt10_sleep_idle (copy_1) @ 48c5fc53, lines asked for:
```
GT10 idle 0.5 s, sky minute 2879643, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 1.0 s, sky minute 2879643, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 1.5 s, sky minute 2879643, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 2.0 s, sky minute 2879644, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 2.5 s, sky minute 2879644, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 3.0 s, sky minute 2879645, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 3.5 s, sky minute 2879645, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 4.0 s, sky minute 2879645, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 4.5 s, sky minute 2879646, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 5.0 s, sky minute 2879646, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 5.5 s, sky minute 2879647, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 6.0 s, sky minute 2879647, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 6.5 s, sky minute 2879647, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 7.0 s, sky minute 2879648, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 7.5 s, sky minute 2879648, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 8.0 s, sky minute 2879649, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 8.5 s, sky minute 2879649, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 9.0 s, sky minute 2879649, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 9.5 s, sky minute 2879650, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 10.0 s, sky minute 2879650, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 10.5 s, sky minute 2879651, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 11.0 s, sky minute 2879651, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 11.5 s, sky minute 2879651, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 12.0 s, sky minute 2879652, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 12.5 s, sky minute 2879652, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 13.0 s, sky minute 2879653, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 13.5 s, sky minute 2879653, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 14.0 s, sky minute 2879653, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 14.5 s, sky minute 2879654, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 15.0 s, sky minute 2879654, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 0.5 s, sky minute 2879642, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 1.0 s, sky minute 2879643, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 1.5 s, sky minute 2879643, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 2.0 s, sky minute 2879644, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 2.5 s, sky minute 2879644, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 3.0 s, sky minute 2879644, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 3.5 s, sky minute 2879645, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 4.0 s, sky minute 2879645, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 4.5 s, sky minute 2879646, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 5.0 s, sky minute 2879646, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 5.5 s, sky minute 2879646, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 6.0 s, sky minute 2879647, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 6.5 s, sky minute 2879647, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 7.0 s, sky minute 2879648, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 7.5 s, sky minute 2879648, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 8.0 s, sky minute 2879648, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 8.5 s, sky minute 2879649, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 9.0 s, sky minute 2879649, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 9.5 s, sky minute 2879650, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 10.0 s, sky minute 2879650, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 10.5 s, sky minute 2879650, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 11.0 s, sky minute 2879651, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 11.5 s, sky minute 2879651, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 12.0 s, sky minute 2879652, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 12.5 s, sky minute 2879652, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 13.0 s, sky minute 2879652, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 13.5 s, sky minute 2879653, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 14.0 s, sky minute 2879653, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 14.5 s, sky minute 2879654, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
GT10 idle 15.0 s, sky minute 2879654, road weather { "known": true, "pass": 0, "why": "mud", "haul_loss": 0.05, "host_loss": 0.05, "since": 2879161 }
```

**test_gt10_sleep_phase (copy_1)** @ 48c5fc53 (rc=1, 219 s)
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [3: { "hash": "0xc57438fe3d153018", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
```

test_gt10_sleep_phase (copy_1) @ 48c5fc53, lines asked for:
```
GT10 snapshot 4230_00.sav: true hash 0xc09b555d6a06b525 events 1327
GT10 road weather told at 2875141
GT10 snapshot 4230_01.sav: true hash 0x524f5876e12ffca7 events 1372
GT10 road weather told at 2876941
GT10 snapshot 4230_02.sav: true hash 0x9ffa421f40626469 events 1376
GT10 road weather told at 2878381
GT10 life 0: the next look at the weather comes 0.00 s after the jump to ten
GT10 snapshot 4230_03.sav: true hash 0x467ae27a7a4bd623 events 1376
GT10 road weather told at 2879161
GT10 snapshot 4230_04.sav: true hash 0xc09b555d6a06b525 events 1327
GT10 road weather told at 2875141
GT10 snapshot 4230_05.sav: true hash 0x524f5876e12ffca7 events 1372
GT10 road weather told at 2876941
GT10 snapshot 4230_06.sav: true hash 0x9ffa421f40626469 events 1376
GT10 road weather told at 2878381
GT10 life 1: the next look at the weather comes 1.75 s after the jump to ten
GT10 snapshot 4230_07.sav: true hash 0xc57438fe3d153018 events 1376
GT10 road weather told at 2878381
```

**test_gt10_sleep_phase2 (copy_1)** @ 48c5fc53 (rc=1, 223 s)
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [2: { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 4112562445, "rests": 3, "hp": 100.0 } WANT { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 3382736733, "rests": 3, "hp": 100.0 }; 3: { "hash": "0xc57438fe3d153018", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
```

test_gt10_sleep_phase2 (copy_1) @ 48c5fc53, lines asked for:
```
GT10 snapshot 7869_00.sav: true hash 0xc09b555d6a06b525 events 1327
GT10 road weather told at 2875141
GT10 snapshot 7869_01.sav: true hash 0x524f5876e12ffca7 events 1372
GT10 road weather told at 2876941
GT10 snapshot 7869_02.sav: true hash 0x9ffa421f40626469 events 1376
GT10 road weather told at 2878381
GT10 life 0: the next look at the weather comes 0.25 s after the jump to ten
GT10 snapshot 7869_03.sav: true hash 0x467ae27a7a4bd623 events 1376
GT10 road weather told at 2879161
GT10 snapshot 7869_04.sav: true hash 0xc09b555d6a06b525 events 1327
GT10 road weather told at 2875141
GT10 snapshot 7869_05.sav: true hash 0x524f5876e12ffca7 events 1372
GT10 road weather told at 2876941
GT10 snapshot 7869_06.sav: true hash 0x9ffa421f40626469 events 1376
GT10 road weather told at 2878381
GT10 life 1: the next look at the weather comes 3.25 s after the jump to ten
GT10 snapshot 7869_07.sav: true hash 0xc57438fe3d153018 events 1376
GT10 road weather told at 2878381
```

**test_gt10_sleep_phase3 (copy_1)** @ 48c5fc53 (rc=1, 243 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
```

test_gt10_sleep_phase3 (copy_1) @ 48c5fc53, lines asked for:
```
GT10 snapshot 18583_00.sav: true hash 0xc09b555d6a06b525 events 1327
GT10 road weather told at 2875141
GT10 snapshot 18583_01.sav: true hash 0x524f5876e12ffca7 events 1372
GT10 road weather told at 2876941
GT10 snapshot 18583_02.sav: true hash 0x9ffa421f40626469 events 1376
GT10 road weather told at 2878381
GT10 life 0: the next look at the weather comes 0.50 s after the jump to ten
GT10 snapshot 18583_03.sav: true hash 0x467ae27a7a4bd623 events 1376
GT10 road weather told at 2879161
GT10 snapshot 18583_04.sav: true hash 0xc09b555d6a06b525 events 1327
GT10 road weather told at 2875141
GT10 snapshot 18583_05.sav: true hash 0x524f5876e12ffca7 events 1372
GT10 road weather told at 2876941
GT10 snapshot 18583_06.sav: true hash 0x9ffa421f40626469 events 1376
GT10 road weather told at 2878381
GT10 life 1: the next look at the weather comes 0.75 s after the jump to ten
GT10 snapshot 18583_07.sav: true hash 0x467ae27a7a4bd623 events 1376
GT10 road weather told at 2879161
```

**test_gt10_sleep_phase4 (copy_1)** @ 48c5fc53 (rc=1, 237 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
```

test_gt10_sleep_phase4 (copy_1) @ 48c5fc53, lines asked for:
```
GT10 snapshot 21330_00.sav: true hash 0xc09b555d6a06b525 events 1327
GT10 road weather told at 2875141
GT10 snapshot 21330_01.sav: true hash 0x524f5876e12ffca7 events 1372
GT10 road weather told at 2876941
GT10 snapshot 21330_02.sav: true hash 0x9ffa421f40626469 events 1376
GT10 road weather told at 2878381
GT10 life 0: the next look at the weather comes 1.00 s after the jump to ten
GT10 snapshot 21330_03.sav: true hash 0xc57438fe3d153018 events 1376
GT10 road weather told at 2878381
GT10 snapshot 21330_04.sav: true hash 0xc09b555d6a06b525 events 1327
GT10 road weather told at 2875141
GT10 snapshot 21330_05.sav: true hash 0x524f5876e12ffca7 events 1372
GT10 road weather told at 2876941
GT10 snapshot 21330_06.sav: true hash 0x9ffa421f40626469 events 1376
GT10 road weather told at 2878381
GT10 life 1: the next look at the weather comes 1.25 s after the jump to ten
GT10 snapshot 21330_07.sav: true hash 0xc57438fe3d153018 events 1376
GT10 road weather told at 2878381
```

**test_gt10_sleep_phase5 (copy_1)** @ 48c5fc53 (rc=1, 202 s)
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [3: { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0xc57438fe3d153018", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
```

test_gt10_sleep_phase5 (copy_1) @ 48c5fc53, lines asked for:
```
GT10 snapshot 31366_00.sav: true hash 0xc09b555d6a06b525 events 1327
GT10 road weather told at 2875141
GT10 snapshot 31366_01.sav: true hash 0x524f5876e12ffca7 events 1372
GT10 road weather told at 2876941
GT10 snapshot 31366_02.sav: true hash 0x9ffa421f40626469 events 1376
GT10 road weather told at 2878381
GT10 life 0: the next look at the weather comes 1.50 s after the jump to ten
GT10 snapshot 31366_03.sav: true hash 0xc57438fe3d153018 events 1376
GT10 road weather told at 2878381
GT10 snapshot 31366_04.sav: true hash 0xc09b555d6a06b525 events 1327
GT10 road weather told at 2875141
GT10 snapshot 31366_05.sav: true hash 0x524f5876e12ffca7 events 1372
GT10 road weather told at 2876941
GT10 snapshot 31366_06.sav: true hash 0x9ffa421f40626469 events 1376
GT10 road weather told at 2878381
GT10 life 1: the next look at the weather comes 0.35 s after the jump to ten
GT10 snapshot 31366_07.sav: true hash 0x467ae27a7a4bd623 events 1376
GT10 road weather told at 2879161
```

**test_gt10_sleep_cured (copy_4)** @ 48c5fc53 (rc=1, 255 s)
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [2: { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 3382736733, "rests": 3, "hp": 100.0 } WANT { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 4112562445, "rests": 3, "hp": 100.0 }]
```
