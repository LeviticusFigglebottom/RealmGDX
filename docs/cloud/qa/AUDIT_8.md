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

## 4. The open country (`claude/pc-country` 7b80328fc, country on, seed 1), by keys
**Tree:** `claude/cloud-qa-country` (the lead's tree + QA's drivers `pt8/ps_ride.gd`, `ps_places.gd`). One ride on foot (566 m), one on horseback (4.3 km: Belorgard, Fenothas, Ithenholt, home, Draunbrook, home), one place of each of the country's 26 kinds used. 0 script errors.

| Row of the slice | Grade | In one line |
| --- | --- | --- |
| 2, the open country | **C** | It carries him without a stop, but it is 2 km wide, and there is nowhere far to go |
| 3, scenic places | **words A, body D so far** | The best writing in the game; the first four pictures show two bare huts alike, and two spots with nothing |
| 5, dungeons out there | not graded | Nothing by the road opened into one; not looked for yet |

**What is good.** Once on the road he was never stopped in 4.3 km, not by a wall, a bank or a tree, nor was he ever held for missing ground. 13 parties on the road, of six kinds, and one bare stretch over 250 m in the whole round. All three hamlets stand where the road ends. The hearths, the saint in the pine, the axe in the oak: I would ride a long way for those cards.

**What bores, blocks or looks unfinished, the worst first:**
1. **No far city, no far anything.** The farthest settlement by road is 989 m away; every town and city is a line on a road post. Row 2 and the hour's ride of S3 cannot be played as written. (lead, worldgen)
2. **Running beats riding.** The mare's trot is 3.9 m/s and she gallops 9.6 for some twelve seconds, then she is blown (`data/ai/mounts.json`). He runs 5.0 m/s and never tires. A rider who holds Shift, as a newcomer does, made **5.1 m/s over 4.3 km**; on foot he made 4.6 to the first hamlet, stops included. The horse gains him almost nothing. The cheapest cure: a trot faster than a man runs, about 6. (motion, PC)
3. **The places do not look like their words.** Four are pictured so far. The farmstead, "a house, a byre and a yard of hens": a path through a wood, no house at the spot (`look8/farmstead_no_house.jpg`). The elder tree, "three times the height of its neighbours": none stands out. The hunting lodge, "antlers on the gable and hounds in a kennel", and the woodcutters' camp, "log stacks, a saw-pit and a lean-to": **the same small thatched hut, bare all round** (`look8/lodge_and_woodcutters.jpg`). Known and in work (`PLACE_BODIES.md`); this is the "before". (Y and all)
   *Corrected at 18:40 UTC: I first wrote that nothing is drawn at any of them. That came from my driver's counter, which does not see these huts. Do not use its "bodies near".*
4. **A rider is told nothing.** In the saddle the HUD says "Dismount" from the first metre to the last; the hunting lodge 14 m from the road has no words for him, only the notice "Found". Say its name in the corner, or let the key slow the horse and ask. (Y, PC interface)
5. **33 blessings, four effects.** Deep roots, Ancestors' nod, Clear head, Light feet, Careful step, Fair meeting, Humble heart: each says "hunting and fighting beasts go better". By the fourth place he has understood that it does not matter which stone he touches. Let a few differ in what he can feel within the hour (warmth at night, the horse's wind, a price, a door), and cut the names of the rest. (Y, SK)
6. **Words from another place.** The manor: "Only wind, and the creak of **rope**." The cairn on a moor: "You learn where the **sand** is firm." Calling into a dry hollow: "The cold **water** clears your head". The gibbet, the hanging tree and the manor all give the same "dead man's purse and ring", the tower and the hillfort the same "rusted blade". (Y)
7. **"The shortage in Galormar ends badly"** is the news at all six places that have news. (Y, U)
8. **"From up here you can see far across the valley."** eight times in one ride, twice within eight minutes. Once for each height is enough. (U)
9. **The night is safe.** He rode from 19:00 to 02:00 through wood and copse and lost no health; nothing came. One ride only. (WE, creatures)

**Not judged:** frames (480 over 100 ms, the worst 0.8 s at Ithenholt, but four games ran on this machine at once); how it looks; the edge of the country; the wild places inside a hamlet; the road post to a city.
**A trap for other drivers:** `LifeJourney.stand` takes its height from Belorgard's landscape. Out in the country that is up to 100 m too deep, and the body falls through the world. Use `world.ground_y_at`. My first run did it four times; that was no fault of the game.
