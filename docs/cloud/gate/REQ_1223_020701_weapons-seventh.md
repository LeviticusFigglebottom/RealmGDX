# Request 1223_020701_weapons-seventh
- lane: weapons-seventh
- branch: claude/pt-barrow-careful
- commit: 2aed133825c8868be759ac89bb13b451ad053d82
- suites: none, see notes

For GT4, please, before what is left of 014358 and 020114 (this one answers two questions the playtest waits for). This branch is the candidate 1e284f877 with a newer driver (own checkout, `--import` once); game code unchanged.
Per run: `<godot> --headless --path game --script res://tests/qa/pt2/pt_barrow_careful.gd -- <args>`, up to 1200 s, two at a time:
1. `arm=sword bandages=4` (once): in every run so far barrow_skeleton_1 is left at the far end of the hero's room, never touched. The driver now goes to every one that is left (`last_ones` in the CAREFUL line): can it be reached, does it fight, does it die?
2. `arm=staff bandages=4` (four times): why some runs stand still for 75 s and why goblins put him down. The driver prints what he and the nearest foe do every 1.5 s (`   . hp ...`), and a roll of all living foes after a fight of over 20 s and at every down (`ROLL`).
3. `arm=wayfarer bandages=0` (three times): these replace the three of 020114 if they have not begun.
In the answer, please: the CAREFUL lines whole; all lines of every `ROLL` block; and for each fight over 20 s and each down the last twelve `   . hp` lines before it.
