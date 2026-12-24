# QA audit 7 (2026-12-24, from 00:45 UTC): the bare hands, and every weapon in hand

**Trees:** the playtest `pc-playtest3` 647215013 (= "before"); the same with `prod-weapons-aim` f48713ff3 and `prod-motion-shoulders` 8405ee92a (= "after", `claude/cloud-qa-arms`). Seed 1.
**Drivers:** `game/tests/qa/pt7/` on `claude/cloud-qa-pl4`. **Pictures:** `look7/`, software renderer, **NOT GPU-verified**: shapes and stance only (the red and blue grass is this renderer's).

## In short
| Asked | Answer |
| --- | --- |
| Does he still go to the crag with bare hands? | **No longer. YES to 647215013.** By keys, by goal and compass alone, title to barrow: steel sword at the crag, clear in 31 minutes with 57 of 100 health; sword in hand in the barrow. One run. On 482ffdcb9, with fists: an hour, 28 health |
| The drawn bow across the aim | **Cured.** Longbow and shortbow: 76 degrees off before, **0 after**, level, lens up, and turned round while drawn. Side on, arm out, string at the mouth (`longbow_before_after_up.jpg`) |
| **The crossbow** | **The same cure makes it worse: 39 degrees off before, 90 after.** Below, 1 |
| The gap between arm and trunk | **Closed** in every pose I have a picture of. Before, the arm's head stood 5 to 14 cm out of its socket in all 45 kits, at rest too; after, 0 |
| **The hand** | **Floats, before and after:** 1.8 to 3 cm of air between hand and glove. Below, 2 |

## 1. The crossbow points across him, and its test is green
`RigAim.line()` (`game/rig/rig_aim.gd`, 57) takes `weapon.global_basis.y` for the tiller. The model's own marks say otherwise: `Base` (0, 0.14, 0.06), `Tip` (0, 0.14, 0.47): **its tiller lies along +Z.** So the cure turns the wrong axis on to the mark, exactly, and the drawn crossbow lies square across his chest with the left arm flung out (`crossbow_with_the_cure.jpg`).
**Why nobody saw it:** `test_shot_as_drawn` AS6 measures the same +Y (line 55), so it is green on this very picture. My own number did too, until picture and number disagreed.
**Cure:** in both places the line from `Base` to `Tip`. `pt7/pr_tiller.gd` prints the marks. A foe's crossbow, if any carries one, goes the same way; I have not looked at that.

## 2. The raised hand does not meet its glove
Sword arm held back for the heavy blow, with a shield on the other: heater 1.8 cm, kite 3.0 cm, sky all round between cuff and hand (`raised_arm_before_after.jpg`; upper row before, lower after). All other kits and poses 0.2 to 0.7, which is what touching parts read. Nobody has named this one yet, and it is on the screen each time he holds the button.
Beside it, "after" only: **the elbow comes to a point** behind the raised arm. The lead says the elbow is being redone.

**Cured since, on `prod-motion-shoulders` 24e171292:** hand and glove meet, 0.7 cm at most over all 46 kits (`raised_hand_24e171292.jpg`; upper row 8405ee92a, lower the new one). In plate and cloak no gap either, from four sides, in five states. **Left: the bare elbow still ends in a point** behind the raised arm.

## 3. The numbers, for CI
`pr_arms.gd -- pics=0`, headless with `--fixed-fps 60`: 46 kits, 225 poses, in some five minutes. At each pose:
- **air** at shoulder, elbow and wrist: the least distance between the drawn skins of two neighbours, in cm. More than 1.5 = the limb touches nowhere.
- **the arm's head out of its socket**, in cm. More than 2 = the owner's gap. Where `ShoulderJoint` draws the arm this is 0 **by construction**: it guards the cure and does not judge it. The pictures and `test_shoulder_closed` do that.
- **degrees between the thing drawn and the way it would fly**, for bows and crossbow.
`pr_air_probe.gd` tries the gauges with planted faults: hand 5 cm out reads 3.4, arm 5 cm out reads 5.0.
**What they do not see:** a gap open on one side only; cloth through cloth.

## Not judged
Thrown axe, javelin, knife and rock: my first blow threw the only one, and what stood there after was an empty hand. Net and flask were caught after the throw. The sling I only glanced at. No cloak, no mail or plate, nobody but the hero; not from the saddle, not crouched.

## Next
The six worlds on next5 (running). Then these pictures again on the next sha of both cures.
