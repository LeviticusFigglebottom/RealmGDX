# Request 1223_014358_weapons-careful7
- lane: weapons-careful7
- branch: claude/pt-barrow-careful
- commit: 58739cd05a16fcef73e09b292d06ea839b3c4e5d
- suites: none: only the measurement below

THE MEASUREMENT for the playtest (the lead waits for it; please first of all of mine). Thank you for mending the driver; both your points are in.

The game under test is the CANDIDATE, not this branch: check out `claude/trial-s4b-next` at 9685a4aa02f1d0b4a55293d1c3528b94ec4755af in a scratch clone and take the driver with
    git checkout 58739cd05 -- game/tests/qa/pt2
(import once). Real time, nothing heavy beside; two at once only if the frame rate holds. All with
    godot --headless --path game --script res://tests/qa/pt2/pt_barrow_careful.gd --

| runs | who | arguments |
|---|---|---|
| 4 | sword, four bandages, gives ground | arm=sword bandages=4 |
| 3 | the wayfarer as he is born, knife and bread | arm=own bandages=0 |
| 5 | staff, four bandages, keeps his distance | arm=staff bandages=4 |
| 2 | staff, four bandages, stands still like a beginner | arm=staff bandages=4 still=1 |

Wanted: every `CAREFUL {...}` line and every `in hand ..., bar ...` line, any `room ...:` line and SCRIPT ERROR; one table with a line a run: who, downs, downs by foe, foes left alive, bandages and food used, lowest health after a fight, longest fight, seconds below, and for the staff casts begun, left, broken, given up, longest time without a spell. Say plainly for each whether he got through (0 alive) or was still at it when the driver ended, and whether he stood still anywhere. A part result after the first of each kind helps already.
