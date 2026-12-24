# Result 1224_194543_creatures (complete, by GT9)
- branch: claude/prod-creatures-bodies @ 99aa609e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 24 December 19:48 UTC, all of it: the two runs the lane asked for.**

**First run (dragon_skeleton, termite_cathedral, mammoth_graveyard, fossil_bed), 24 of 32: one pattern, BS3.** Eight of the acts at the thing are red, and always for the same part of the check: the prompt is right, E does it and he is told what came of it, but the body's `vdigest` is the same before and after ("changed false"). So the act happens and the body does not show it (or its digest does not count it). Red: dragon_skeleton rob, respects, read; mammoth_graveyard rob, respects, read; fossil_bed respects, read. fossil_bed rob does change the body.

**Second run (wolf_den, monster_lair, bone_pit): all green.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies_stand (Y_BODIES=dragon_skeleton,termite_cathedral,mammoth_graveyard,fossil_bed) | 99aa609e | **FAIL** rc=1 | 808 | 4.5 | 0 |
| test_place_bodies_stand (Y_BODIES=wolf_den,monster_lair,bone_pit) | 99aa609e | pass | 561 | 4.4 | 0 |

**test_place_bodies_stand (Y_BODIES=dragon_skeleton,termite_cathedral,mammoth_graveyard,fossil_bed)** @ 99aa609e (rc=1, 808 s)
```
FAIL BS3 dragon_skeleton rob done at the thing, and seen  [0.6 m short, '[@interact] Dig for grave goods' (his words: 'Dig for grave goods') | You break a shard of dragon bone from the end of a rib. Far off, something calls once. Crows follow you for a while. (Ill omen: trouble on the road is more likely to find you.) | changed false]
FAIL BS3 dragon_skeleton respects done at the thing, and seen  [0.6 m short, '[@interact] Pay your respects' (his words: 'Pay your respects') | You walk the whole length of it, from the tail to the empty eye. It takes a while. (Ancestors' nod: trouble on the road is less likely to find you.) | changed false]
FAIL BS3 dragon_skeleton read done at the thing, and seen  [0.7 m short, '[@interact] Read the stones' (his words: 'Read the stones') | A ribcage big enough to camp in. Cultists have scratched marks on the vertebrae. You learn of the hedge-bank warren, about 130 m west of here. It is on your map now. | changed false]
FAIL BS3 mammoth_graveyard rob done at the thing, and seen  [0.6 m short, '[@interact] Dig for grave goods' (his words: 'Dig for grave goods') | You saw until your arm burns, and carry off a length of ivory. The wind comes round. Crows follow you for a while. (Ill omen: trouble on the road is more likely to find you.) | changed false]
FAIL BS3 mammoth_graveyard respects done at the thing, and seen  [0.6 m short, '[@interact] Pay your respects' (his words: 'Pay your respects') | You lay your hand on a rib as thick as your body. It is not as cold as the ground. (Ancestors' nod: trouble on the road is less likely to find you.) | changed false]
FAIL BS3 mammoth_graveyard read done at the thing, and seen  [0.7 m short, '[@interact] Read the stones' (his words: 'Read the stones') | Tusks and ribs thaw out of the ground every summer. Ivory hunters come with saws. You learn of the scarecrows' wedding, about 190 m south-east of here. It is on your map now. | changed false]
FAIL BS3 fossil_bed respects done at the thing, and seen  [0.6 m short, '[@interact] Pay your respects' (his words: 'Pay your respects') | You brush the dust from one long jaw and leave it to the evening light. (Ancestors' nod: trouble on the road is less likely to find you.) | changed false]
FAIL BS3 fossil_bed read done at the thing, and seen  [0.6 m short, '[@interact] Read the stones' (his words: 'Read the stones') | Bones of creatures nobody has seen alive, in stripes of clay. Scholars pay for them. You learn of the wall between two hearths, about 200 m north of here. It is on your map now. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 17, "dropped": 15, "make_ms_max": 1868.323, "set_ms_max": 18.597, "faces": 6542 }]
```
