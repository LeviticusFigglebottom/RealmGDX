# Result 1224_013003_cloud-u-enlist (part, 10 to come, 02:28 UTC, by GT8); open parts not begun by GT8 at 19:09 UTC on 24 Dec: free for whoever is idle
- branch: claude/cloud-u-next6@1673239d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_enlist_serve | 124 | 3000 | 0 | 0 |
| test_service_rules | 0 | 29 | 0 | 0 |

**test_enlist_serve** (rc=124, 3000 s)
```
  .. no time passed at the inn (d1082 07:04 (+40h04)): { "ok": false, "id": "sleep" } | You wait 11 h. It is 18:01. | offered ["wait_hour", "wait_dusk", "leave"]
(tail)
PASS [BATTLE] fought to its end (a sally at the siege lines, or a field the Chronicle takes)  ({ "seq": 2, "local": true, "why": "service_sally", "outcome": "ours", "n": [9, 3], "lost": [0, 2], "player_kills": 2, "band_kills": 0, "text": "The sally is thrown back through the gate.", "ok": true })
  after the battle: After the battle / the Kingdom of Zanaeholt / Leave /  / The field is ours. You stood in the line to the end. The captain counts 1 of theirs to you and your file. You are made file-leader: 15 copper a day, and 2 men take their orders from you. The serjeant pays on the drumhead: 1
PASS [LINE] a card reckons the day: a battle stood, and marks for it and for what WarTip counted  (marks 4 battles 1 kills 1; tip { "outcome": 2, "lost_theirs": 1, "cap": 1, "excess": 1, "standing": 1.05, "cap_frac": 0.105, "capped": true, "by_player": 2, "raw_outcome": 0, "raw_lost_theirs": 2 })
PASS [PAY] the serjeant pays on the drumhead what was owed, into the one purse, or says it is late  (owed before 0, purse 255 -> 265, owed now 0)
PASS [REGARD] the realm thinks better of him for it  (0 -> 81)
PASS [RISE] made file-leader for what he did in the line: a higher wage  (rank 1 after 1 battles, 4 marks)
PASS [RISE] the serjeant's roll has him so  (The Recruiting Serjeant / Serjeant Tilda Crane, for the Kingdom of Zanaeholt / Leave /  / "File-leader in the host of the Kingdom of Zanaeholt, until day 1087," Serjeant Tilda Crane reads from the roll. At war with the Kingdom of Haledor. Its host, 64 str
  .. no time passed at the inn (d1082 07:04 (+40h04)): { "ok": false, "id": "sleep" } | You wait 11 h. It is 18:01. | offered ["wait_hour", "wait_dusk", "leave"]
```

**test_service_rules** (rc=0, 29 s)
```
```

Extensions built from the branch's own sources, fresh import, at most two games of this branch at a time (other branches' suites beside them).

**test_enlist_serve, first run: it stood still and never ended.** 21 rows were green, up to RISE "the serjeant's roll has him so"; then, waiting at the inn for the second drum, it said "no time passed at the inn (d1082 07:04 (+40h04))" and no more, the processor busy, until the guard cut it. A traced copy (the same test with one print in `_wait`, kept local) passed 25 of 25 in 388 s: there the days went on, d1081, d1082, d1083, and the drum came on the third. So it comes and goes. `_wait` (test_enlist_journey.gd) has no bound in real time: when the inn passes no time it goes round for ever, and it prints a reason only once. Why no time passed that morning is not known: sleep was refused, although waiting was still offered.

