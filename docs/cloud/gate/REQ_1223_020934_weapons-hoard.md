# Request 1223_020934_weapons-hoard
- lane: weapons-hoard
- branch: claude/pt-barrow-careful
- commit: 2c4da24dafa8f0b1dc951ca51e81a99ac2474969
- suites: none, see notes

For GT4: a newer driver for 1223_020701 (game code the same). If 020701 has not begun, use this commit for all its runs; if it has, do only this one more:
`<godot> --headless --path game --script res://tests/qa/pt2/pt_barrow_careful.gd -- arm=sword bandages=4` (once, up to 1200 s).
New in it: after the round of the rooms he opens the hero's chest without striking the leader who stands at it, and notes when that one wakes and whether he comes (`   HOARD {...}` and `hoard` in the CAREFUL line). Then he goes to every one that is left.
In the answer, please: the HOARD line, the CAREFUL line whole, every `ROLL` block. If the driver does not parse, tell me the line and mend it in your clone if it is a word.
