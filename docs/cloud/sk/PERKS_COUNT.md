# The 400 perks, counted (SPEC_LEDGER P04)

From the `kind` marks in `data/progression/skill_trees/<skill>.json` (30 December). The lint ST13 holds the marks, and
`test_sk_acts_rules.gd` ACTR0 counts them again. **33 let him do something he could not do; 367 move a number.** Every skill
has an act by level 50 (tier 2); what each act is, by which key, stands in `ACTS.md`.

| Skill | Acts | Numbers | The acts (tier and side) |
| --- | --- | --- | --- |
| athletics | 1 | 19 | 2b |
| blade | 4 | 16 | 2a, 4a, 6b, 9a |
| charm | 1 | 19 | 2b |
| elements | 1 | 19 | 2a |
| engineering | 1 | 19 | 2a |
| heavy | 3 | 17 | 2a, 4b, 6b |
| leadership | 1 | 19 | 2a |
| medicine | 1 | 19 | 2a |
| mysteries | 1 | 19 | 2b |
| polearm | 4 | 16 | 1b, 2a, 7a, 9b |
| ranged | 1 | 19 | 2a |
| riding | 2 | 18 | 2b, 3a |
| roguery | 1 | 19 | 2a |
| scouting | 1 | 19 | 2b |
| short | 3 | 17 | 2b, 7a, 9b |
| smithing | 1 | 19 | 2a |
| stewardship | 1 | 19 | 2b |
| tactics | 1 | 19 | 2b |
| trade | 1 | 19 | 2b |
| unarmed | 3 | 17 | 1a, 2a, 4a |
| **all** | **33** | **367** | |

So the letter of the plan ("each perk changes a verb, '+3%' is not") is not met by the count, and is not claimed. What holds
instead: a number is a step that is felt (`min_step`, by default a tenth), some that were read by nothing or by too little were
mended and are played in the walked valley (`test_sk_perks_felt.gd`: the climber, the bandage, the healer's price, the chilled
man's breath), and a card says of a perk that would add nothing to this hero that it would not.
