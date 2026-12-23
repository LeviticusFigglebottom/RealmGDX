# LOOK 1: the first five minutes, only looked at

QA, the fourth session, 2026-12-23, on the lead's order of 07:10 ET. **Tree:** next4 69fef55be, seed 1, A New Journey as offered. Driver `pt_look.gd`, `claude/cloud-qa-rows` 15e8906f5.
**llvmpipe / Compatibility renderer, NOT GPU-verified.** Judged here: shapes, stance, places, words, layout. **Not judged: colour, light, fog** (the neon grass is this renderer's). From here on every replay of QA's begins with this minute.
The owner's five points are all here to be seen, and QA had none of them, because it had never looked.

| What | Grade | What a newcomer sees |
| --- | --- | --- |
| Title, New Journey | **B+** | Clear, handsome, readable in one look |
| The hero, standing | **C-** | A bare sword and a raised shield in a market street at three in the afternoon, beside a dog. The shield hides him from the left. The arms do not hang. (`look/front.jpg`) |
| The compass | **D** | The goal is "Reach the door of the Sunken Flagon". Turned straight at the Flagon, the only mark on the strip stands 40 degrees to the right |
| The goal line | **C** | Halfway down the left edge, thin, without a frame, across the house fronts; it reads as part of the picture |
| The map | **D** | A small green blob in an empty sheet. The Flagon is not on it. A blue "Quest" pin stands on a Hilltop Watchtower nobody has spoken of (`look/map.jpg`) |
| The town | **B** | Alive and legible: market, well, smithy, people, animals, a dog who sits by him. The best of the five minutes |

## What else he sees that no row of ours says
1. **"The road ends at dusk, at a village with its lamps already lit."** Then the curtain rises on a sunny afternoon with sharp shadows. It is 15:00, and every window and lamp burns. (Z; look)
2. **At the Flagon's door the goal says "Go into the Flagon", and two metres before it the key says "Rest at the tavern".** One step nearer it says "Enter". He is asked to choose between two verbs for one door. (Z, MQ; `look/at_the_door.jpg`)
3. **The map speaks of a sea:** "Neap Tide. The sea caves are flooded. The sand bar is under water", and a comet, before it says where he is. Belorgard lies in a closed valley. "You stand in steppe", among firs and willows. (the PC's interface lane)
4. **The first thing his pack tells him is a reproach:** "Too heavy to swim well (16.0 kg, over 15 kg): you will sink in deep water", about the kit the game has just given him. (W, X)
5. **In the pack's picture** the sword's point runs down against his boot and the frame cuts off the shield. (motion, interface; `look/pack.jpg`)
6. **The character page has no character:** no trade, no health, no face; "AP 12% · Poise 1.05x · Riposte 0.68s · Stamina 0.91x". (SK, interface; `look/character.jpg`)
7. **Eighteen keys at once** under F1. The two mouse buttons are told apart by one white pixel or so; "JIM" and "17" read as words, not as J, I, M and 1 to 7. (T; `look/arrival_and_help.jpg`)
8. **Health, stamina and will, and the quick bar, are dark on dark** in the lower corners. This may be the renderer: PC, please look.
9. **Other people carry bare swords through the market too.** With his own it makes a peaceful town look like a muster. (people)
10. **Through his eyes** the shield fills the lower left quarter of the view while nothing threatens him. (motion; `look/through_his_eyes.jpg`)

**What I would do first:** arms put away until there is a reason; the goal on the compass and on the map; one verb at the Flagon's door; and a card that tells the hour it is.

## The wolves and the rider: which rule keeps their blows off him
`BeastStriker.jaw` (`game/ai/beast_striker.gd`) is a line at a **fixed height, 0.58 to 0.62 m above the wolf's own feet**, 0.42 to 0.92 m before it, 0.16 m thick, and `sweep` tests it against the hurtboxes of the men it is given, and nothing else.
| 25 s, the same three wolves | Springs | Jaw touched him | Blows | Lowest box of his |
| --- | --- | --- | --- | --- |
| On foot | 12 | 12 | 12 | shin, 0.48 m over the ground |
| In the saddle | 13 | **0** | **0** | shin, **1.67 m** |

The nearest a jaw came to the rider was 0.63 m, always below his boot. Nothing solid stood between. **The horse has no hurtbox and is not among the targets,** so nobody can hurt her either. So it is not a rule that spares riders, but a missing one: either a wolf springs up at a rider's leg, or it bites the horse and she shies, is hurt and may throw him. The second is what a player expects. (weapons, motion, creatures) Outlaws' blades reach him (7 blows in 30 s).
