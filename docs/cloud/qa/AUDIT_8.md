# QA audit 8 (2026-12-24, from 17:15 UTC): both arm cures together, and six worlds on next6

**Trees:** `claude/cloud-qa-arms2` = the playtest a95f9e4d8 + `prod-weapons-aim` a630e2f42 + `prod-motion-shoulders` 24e171292; `claude/cloud-qa-next6` = next6 0515da930 + QA's drivers. Seed 1. **Pictures:** `look8/`, software renderer, **NOT GPU-verified**: shapes and stance only.

## 1. The two arm cures together: YES, take them in
| Asked | Answer |
| --- | --- |
| Do they fit together? | One clash, `voxel_rig.gd` `sync_skin`: sync, then `_shoulders_step`, then `_cloak_hangs`, and both cures work |
| Gaps at shoulder, elbow, wrist | **None.** 45 kits, 225 poses: 0.7 cm at most (1.5 would be a floating limb). The 46th, `wpn.pole.lance`, my driver cannot make |
| Longbow, shortbow | **0 degrees off** the shot: level, lens up, turned round while drawn. It looks like an archer (`look8/longbow_joined.jpg`) |
| **The crossbow** | **Cured: 0 degrees off** in all three, measured along its own marks (90 on f48713ff3) |
| Thrown axe, javelin, knife, rock | Judged by number for the first time (AUDIT_7 could not): limbs joined at full draw. Net and flask are thrown at once and were only caught after the throw |

**Left, and small: the crossbow's front hand holds nothing.** It is closed round air a hand's breadth beside the stock, seen from the side, the front and his own lens (`look8/crossbow_front_hand.jpg`). It does not stop the playtest. (weapons)
**Not judged:** a spell cast from the staff (none was readied, so he only stood there); the saddle; crouching; anybody but the hero. GT4 has `test_shot_as_drawn` AS7 red on a630e2f42 (the forearm 14 and 16 degrees off the arrow at the lens's highest and from the saddle); on my pictures at 26 degrees up nothing of it can be seen.

## 2. The people in the Flagon live in another town
Marta, asked about herself: "I'm the best chandler in **Brackenford**." Brannoc: "Welcome to **Brackenford**, Traveller." The town outside the door is Belorgard. Earlier audits named the sentence; this is the cause: `inn_cast.json` brings its own town with its own lord, and nothing rewrites it for the journey. `TownWorld.refresh` does so for the valley's people only.
So the first people a newcomer talks to live under "Lord Aldo Fenwick" while the street lives under Cedric of Selibrook and the Empire of Caelenwyn. Because the inn never hears of the world outside, it can never sound like Dark Age or the Free Cities either.
**Red test:** `game/tests/qa/pt8/test_q8_inn_town.gd` on `claude/cloud-qa-next6` cdcd05f5f: QI2, QI3 red; QI1, QI4 (controls) green. (X, PR)
Beside it: he goes in at 15:12 and the inn says "**Dusk** at the Sunken Flagon", "The Sunken Flagon is full tonight" (`inn_evening.gd` 1893, `inn_hud.gd` 296: fixed words). The valley's card was cured of this; the inn was not.

## 3. Six worlds
Being played.
