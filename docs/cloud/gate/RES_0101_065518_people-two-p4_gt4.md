# Result 0101_065518_people-two-p4_gt4 (part, 07:06 UTC, 2 to come)
- branch: claude/prod-people-p4-join; run on ba75789d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**test_sk_teachers_live on ba75789d (the run is not over): the lessons are back. TL1, TL3, TL4 and TL5 are green,** and the smith, the trader, the steward and the scout have their row as the second line of the questions. **TL2 is red, and it is older than the menu:** the smith refuses a second lesson that day in his words and teaches again next morning, all as wanted; what fails is "another still teaches", for **Marta, met at 18:00, has no lesson's row** (`"row": ""`; in the long list `charm: marta_quillfeather ''` too). GT3 has the very same red with the very same empty row on Z's tip without the menu. By the code I take it that she is still in her first talk of Wilkin then, whose page has only its own rows, and the suite puts off only `later` and `refuse` (test_sk_teachers_live.gd:130). So not a reason to hold the head; the suite should greet her first (LJ.meet_marta), or ask another teacher in that row.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 243 | 3.5 | 0 | - | ba75789d |

To come: test_sk_teachers_live, test_own_past
