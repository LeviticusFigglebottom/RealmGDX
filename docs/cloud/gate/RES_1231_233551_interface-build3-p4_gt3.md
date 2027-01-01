# Result 1231_233551_interface-build3-p4_gt3 (part, 1 to come, 00:41 UTC, by GT3)
- branch: claude/prod-interface-build @ c46dc4d61; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_sk_magic_binding.** Whoever takes one of these: name it in your RES file, and it leaves this list.

Runs on fe4e1cbc9, the branch's newer commit (asked: 078869488).

**test_life_house_inside, HI0: OLD, not yours.** Three houses, one in each hamlet, have no inside with bed, chest and hearth; batch 10 had the same row with the same hamlets red (63154ca6, 86ae59887d). The suite ends at that row, so **its other rows said nothing about your change of valley_house_inside.gd.** CT's request 1231_204324_ct-insides-p4 reports this suite green on its branch claude/cloud-ct-insides-p4; with that branch under yours it would speak.

**What runs from 00:24 UTC on runs on c46dc4d61, the branch's newer commit.**

(00:42 UTC: on claude/cloud-z-p4 5e70e959e the same suite is green, 17 of 17. But valley_house_inside.gd differs there from yours in three lines, so your change itself is still untried: run it again when the two are joined.)

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_life_house_inside | **red** | 137 | 4.5 | 2 |
| test_vault_lodgers | PASS | 59 | 4.6 | 2 |

test_life_house_inside:
```
FAIL HI0 New Journey boots; each house has an inside with a bed, a chest and a hearth  [without: ["s216172782113783831:settlement_hamlet_1_b28", "s216172782113783847:settlement_hamlet_2_b12", "s216172782113783836:settlement_hamlet_3_b9"]]
```
