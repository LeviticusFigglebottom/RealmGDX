# Request 1223_010852_weapons-careful
- lane: weapons-careful
- branch: claude/pt-barrow-careful
- commit: e046b6b46c40a687689905223c3f5eee42ed33e9
- suites: pt_barrow_careful sword, staff

A trial of a new driver, not the measurement: game/tests/qa/pt2/pt_barrow_careful.gd (a careful beginner in the Hollowbone Barrow). It has never run. Please run in real time, beside nothing heavy:

1. godot --headless --path game --script res://tests/qa/pt2/pt_barrow_careful.gd -- arm=sword
2. the same with arm=staff

If it does not parse or a call is wrong in a plain way (a name, a type), mend it in the scratch clone, go on, and write the change into the answer as a diff. Wanted in the answer: the `CAREFUL {...}` line, the line `in hand ..., bar ...`, any `room ...:` lines, SCRIPT ERRORs, how long a run took, and whether he looks stuck anywhere (standing back without end, never casting, never binding). After it is right I ask for seven runs of each on the final candidate.
