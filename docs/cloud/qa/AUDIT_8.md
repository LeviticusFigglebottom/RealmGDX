# QA audit 8 (2026-12-24, from 17:15 UTC): both arm cures together, and six worlds on next6

**Correction, 25 December:** the farmstead has its house and byre; they stand some 30 m from the spot its words come from, and my pictures looked the other way. What sections 4, 6, 11 and 12 say of an empty farmstead is withdrawn (AUDIT_9, section 6).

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

## 3. Six worlds, two days in each, on next6 0515da930 (seed 1, the seed New Journey offers)
The same player in each: round the town, every word on the HUD tried once, everybody asked. 6 runs, 0 script errors. Sentences heard, prices and buttons left out, and how many of them two worlds share:

| | heard | Old Empire | Dark Age | Provinces | Free Cities | Frontier | Wide Country |
| --- | --- | --- | --- | --- | --- | --- | --- |
| The Old Empire | 128 | | 36 | 53 | 66 | 56 | 73 |
| Dark Age | 84 | 36 | | 37 | 34 | 35 | 32 |
| Shattered Provinces | 129 | 53 | 37 | | 51 | 51 | 48 |
| Free Cities | 136 | 66 | 34 | 51 | | 70 | **73** |
| Frontier Colonies | 122 | 56 | 35 | 51 | 70 | | 54 |
| The Wide Country | 136 | 73 | 32 | 48 | 73 | 54 | |

26 sentences are the same in all six, nearly all of them stalls and menus. **The control: The Old Empire played twice shares 87 of 128 with itself.** Free Cities and The Wide Country share 73 with each other: nearly as much as one world with itself.
- **Told apart at once: Shattered Provinces and Frontier Colonies, B.** "They took the miller boy for the levy. Just seventeen." "The lord's steward wants every blade in town." "There's no crown behind us. If the wall falls, nobody rides to mend it."
- **Dark Age: C+.** "Keep to the road and be in by dark. That's the only law that matters." But also "Good harvest", "Bread, at least, we have", and Harvest Home in two days.
- **Free Cities and The Wide Country: D. They are the Old Empire.** In all three somebody says **"One realm, nearly everywhere you can walk. People ask how long it'll hold."** In Free Cities: "Hilde of Quenimund rules from so far off that the orders arrive stale."
- **And the people are right, the world is wrong.** What the Chronicle holds on the first morning of seed 1, against the world's own rule for its greatest realm (`politics.max_realm_share`):

| World | Its rule | On next6 | On PR's `cloud-pr-six` c10ccf377 |
| --- | --- | --- | --- |
| Free Cities | 0.30, 4 to 6 realms | **0.57**, a kingdom; 3 realms, one of them a free city | **0.57**, now a republic; 2 realms |
| Dark Age | 0.40, 2 to 4 realms | not asked | **0.70**, a kingdom |
| The Wide Country | 0.45, 3 to 5 realms | not asked | **0.73**, a kingdom |
| Shattered Provinces | 0.12, 10 to 14 realms | not asked | **0.23**; 13 realms |
| Frontier Colonies | 0.18 | not asked | **0.39**; four colonies, which is what the card promises |

  PR's cure gives Free Cities a republic instead of a king, and that helps the words. The size stays. **One seed only, but it is the one every newcomer gets.** Either the history before the first day keeps to the rule, or New Journey offers a first seed on which each world is what its card says. The second costs an hour. (PR)
- **The same three doors in every world:** "I taught you your trade once"; somebody catches his sleeve before the Flagon, "there's someone at the back table asking for you", word for word; "the carters' guild has a wagon with no floor". Good once. Who starts a second world meets them within the hour. (X, MQ)
- **To the eye (PR's tree c10ccf377, country off as shipped, seed 1; `look8/three_worlds.jpg`, from above: Old Empire, Dark Age, Free Cities).** Dark Age has lost its bunting, its banners and a stall, and shows its board: that is right, and new since AUDIT_6. **All else is one town three times:** the same houses, trees, smoke, dog and sunshine; the hero wears the same shield; from the roofs no difference in any of the four directions. Free Cities and the Old Empire I cannot tell apart at all. "Rich trade city-states" could at least have two more stalls, a foreign carter and a guild's banner in the square. (PR, look)

## 4. The open country (`claude/pc-country` 7b80328fc, country on, seed 1), by keys
**Tree:** `claude/cloud-qa-country` (the lead's tree + QA's drivers `pt8/ps_ride.gd`, `ps_places.gd`). One ride on foot (566 m), one on horseback (4.3 km: Belorgard, Fenothas, Ithenholt, home, Draunbrook, home), one place of each of the country's 26 kinds used. 0 script errors.

| Row of the slice | Grade | In one line |
| --- | --- | --- |
| 2, the open country | **C** | It carries him without a stop, but it is 2 km wide, and there is nowhere far to go |
| 3, scenic places | **words A, body D** | The best writing in the game; of 26 kinds pictured only the gibbet and the hanging tree look like their card |
| 5, dungeons out there | not graded | Nothing by the road opened into one; not looked for yet |

**What is good.** Once on the road he was never stopped in 4.3 km, not by a wall, a bank or a tree, nor was he ever held for missing ground. 13 parties on the road, of six kinds, and one bare stretch over 250 m in the whole round. All three hamlets stand where the road ends. The hearths, the saint in the pine, the axe in the oak: I would ride a long way for those cards.

**What bores, blocks or looks unfinished, the worst first:**
1. **No far city, no far anything.** The farthest settlement by road is 989 m away; every town and city is a line on a road post. Row 2 and the hour's ride of S3 cannot be played as written. (lead, worldgen)
2. **Running beats riding.** The mare's trot is 3.9 m/s and she gallops 9.6 for some twelve seconds, then she is blown (`data/ai/mounts.json`). He runs 5.0 m/s and never tires. A rider who holds Shift, as a newcomer does, made **5.1 m/s over 4.3 km**; on foot he made 4.6 to the first hamlet, stops included. The horse gains him almost nothing. The cheapest cure: a trot faster than a man runs, about 6. (motion, PC)
3. **The places do not look like their words.** All 26 are pictured (`look8/places_a.jpg`, `places_b.jpg`; many by dusk or night, for the clock ran, so of the darkest I say nothing).
   - **Right:** the gibbet cage, standing in its field, the best of them; the hanging tree, pale and dead.
   - **Another thing than the card says:** the hunting lodge ("antlers on the gable, hounds in a kennel") and the woodcutters' camp ("log stacks, a saw-pit") are **the same bare thatched hut** (`look8/lodge_and_woodcutters.jpg`); the peat cuttings ("stepped trenches, drying stacks") are a hut too; the hillfort ("concentric earth banks on a hilltop") is the stump of a round stone tower on the flat.
   - **Nothing to be seen where he stands:** the farmstead ("a house, a byre and a yard of hens", a path in a wood, `look8/farmstead_no_house.jpg`), the tor ("stacked grey blocks"), the cairn "as high as a house", the haystack "as big as a church", the gate in the hayfield, the two crofts, the stumps. For the scenic ones the cause is known: **their forms are on Y's `cloud-y-join6` and not in the country's tree.** Join it before the next look at row 3. (lead, Z, Y)
   *Corrected at 18:40 UTC: I first wrote that nothing is drawn at any of them. That came from my driver's counter, which does not see these huts. Do not use its "bodies near".*
4. **A rider is told nothing.** In the saddle the HUD says "Dismount" from the first metre to the last; the hunting lodge 14 m from the road has no words for him, only the notice "Found". Say its name in the corner, or let the key slow the horse and ask. (Y, PC interface)
5. **33 blessings, four effects.** Deep roots, Ancestors' nod, Clear head, Light feet, Careful step, Fair meeting, Humble heart: each says "hunting and fighting beasts go better". By the fourth place he has understood that it does not matter which stone he touches. Let a few differ in what he can feel within the hour (warmth at night, the horse's wind, a price, a door), and cut the names of the rest. (Y, SK)
6. **Words from another place.** The manor: "Only wind, and the creak of **rope**." The cairn on a moor: "You learn where the **sand** is firm." Calling into a dry hollow: "The cold **water** clears your head". The gibbet, the hanging tree and the manor all give the same "dead man's purse and ring", the tower and the hillfort the same "rusted blade". (Y)
7. **"The shortage in Galormar ends badly"** is the news at all six places that have news. (Y, U)
8. **"From up here you can see far across the valley."** eight times in one ride, twice within eight minutes. Once for each height is enough. (U)
9. **The night is safe.** He rode from 19:00 to 02:00 through wood and copse and lost no health; nothing came. One ride only. (WE, creatures)

**Not judged:** frames (480 over 100 ms, the worst 0.8 s at Ithenholt, but four games ran on this machine at once); how it looks; the edge of the country; the wild places inside a hamlet; the road post to a city.
**A trap for other drivers:** `LifeJourney.stand` takes its height from Belorgard's landscape. Out in the country that is up to 100 m too deep, and the body falls through the world. Use `world.ground_y_at`. My first run did it four times; that was no fault of the game.

### By night (the lead's order of 14:25 ET; two rides more)
The same round from 21:00 to 07:39: **health 100 from first to last.** Nothing came for him in 4.2 km of road, half of it through woods. A wight, a boar and two bandits were about somewhere, none of them in his way. He met ten parties, **three of them families on the move between nine and eleven at night,** and a farmer. The night is the day with less light. Families should be behind a door by then, and one thing in the wood should be awake. (WE, U)
**The second, 22:59 to 09:50, the same:** health 100 throughout, four parties met in eleven hours, a family among them at a quarter past eleven. Three nights ridden in all, some 24 hours in the dark and not one danger met. Dark Age's hungry night (PR) is made for this; the country of every world wants a little of it.
**An unseen wall, found at Fenothas (-523, 54).** The rider stopped dead on the open road before the houses. What stands there is `RegionPager`'s own fence (`_site_fence`): a solid box of 74 x 55 m, 90 m high, over a quarter that is wanted and not yet built, "nobody walks into a building still to come". He came faster than the builder. It has nothing to do with the night: on the day's ride the quarter was up in time, on this one it was not, and in a third try, set down close by at 14:04, he stood before the box for his whole 25 seconds; a second box, 42 x 36 m, lay across the road behind it. This is what row 2 rules out by name. A machine with four games on it is slower than the owner's; how often it happens on a quiet one is being measured. (perf, worldgen) Driver: `pt8/ps_across_the_road.gd`.

## 5. To a far town by the road post (pc-country 7b80328fc, country on)
Halafell, 9.2 km, "1.0 h": E at the waystone, a card, and he stands there; about 20 s of it a curtain, the worst frame 2.1 s (two other games ran beside it). It works, and it is no journey: nothing of the 9 km is seen. He came in the evening again, so of its shops only the inn, the stable, the cookshop and the tavern were open; their words are good ("Horses sink out here. Take a punt instead").
- **Still there from AUDIT_6:** all four stalls sell the one thing, timber, at 48 now, which was 8 yesterday on next5; barred shops still offer their theft; "Klaamer **~ter** Zwanmere", "Saint **~van** Rietveen's". (W, CT)
- New: "**No one travellers** sit close to it with their backs to the dark" at the camp by the road. (Y, U)

## 6. Y's tree of bodies, `cloud-y-bodies` a9176a912: the first 15 of 40 kinds, by day
`look8/y_places_a.jpg`, all at ten in the morning, from 26 m and from 9 m. **A great step: 11 of the 15 can be named without the card.** Best: the wayside shrine with its carved figures, the picture stone, the gallows, the hermit before his cottage, the standing stones, the windmill, which is a windmill at last.
- **Each stands in a shaven disc:** round every place the tall grass ends in a hard circle, some 14 m wide, and inside is bare green. Clearest at the battlefield. The renderer here cannot be trusted for colour, but the edge is there from all sides. Please look at it on the PC: thin the grass out, do not cut it. (nature, Y)
- The bandits' camp is a stone keep with battlements; the fairy ring is one small arc of mushrooms on a steep slope; the witch's hut shows a blank wall to the way he comes; the farmstead still has nothing at its spot, though houses stand some way behind.

**The other 25 kinds, out in the country (`look8/y_places_b.jpg`; the doubtful ones near by, `y_places_close.jpg`). The scenic forms are there, and they are lovely:** the sawmill with its wheel and stream (`look8/sawmill.jpg`, the best place in the game to look at), the haystack with its ladder, the crofts, the eleven shirts on the line, the scarecrows' wedding, the axe in its oak. Row 3 with this tree: **B-** by shapes.
What spoils them, the worst first:
1. **A hut buried in a hillside.** The peat cuttings at (938, -905): a slope of some 45 degrees goes through the wall up to the roof. The altar at (-937, 692) and the tor at (-855, -917) lie on slopes as steep. Worldgen's ground for places is not joined yet; these three show why it must be.
2. **Trees grow through the walls.** A full fir stands inside the hillfort's tower at (-168, -916); at the manor (-587, -189) trunks stand where a house should be, and I see no house.
3. **Here the grass is not cut at all,** and the low things drown in it: of eleven stumps one is to be seen, the wedding guests stand in it to the chest, the plague pit is some sticks. In Belorgard's valley it is the other way round, a shaven disc. One rule for both: short grass by the thing, longer by and by, no edge.
4. Still another thing than the card: hillfort (a stone tower), peat cuttings, charcoal burners, woodcutters and hunting lodge (one hut for all four). Known, in `PLACE_BODIES.md`.

## 7. By the roads' mouths into a dungeon (pc-country 7b80328fc, seed 1, the lead's order of 14:25 ET)
He is set down 15 m from each mouth, walks up, goes in by E, plays with sword, guard and dodge, reads what is to be read, and works a puzzle by walking up to the thing the clue names and pressing E. (He knows the way better than a player does: the proof bot's memory leads him, so his minutes are a quarter of a real player's at best.)

| Mouth | What lies behind | How it went |
| --- | --- | --- |
| Near Draunbrook | **The House That Counts Its Dead**, crypt, two levels | **Cleared, door to door: YES.** 11 of 14 rooms, five fights, the founder slain with 29 health left, out by the same mouth |
| Kasir's Steeple | tower, three levels | **Cleared: YES.** 6 of 8 rooms, the lich slain with 61 left, out by the mouth |
| Fenothas Delvings | mine, two levels | **Cleared: YES,** 12 of 12 rooms, 13 fights, the cave troll slain at the second try with 38 health left. The way out not judged: my player did not find it in 18 seconds and stopped |

- **The first dungeon a newcomer meets can be finished with his own hands now.** That was the hardest no of ROWS_4 ("cannot be finished by any key"). The roll cut in the wall says in which order the house died; five bells hang in the court with the names cast in them; "Dessa is called. 1 / 5 names are told in their order"; at the fifth the gate lifts. Then four who swore on a book, and their hands to be turned back to it. No panel anywhere. **Row 5 for this one: A-.** It is the best hour in the game, and the rest should be measured by it. (dungeons, DB)
- The words at the mouth are right and useful: "a hold, two levels down: under the half hour; a fair match for you".
- The bosses can be read: "takes the long sword in both hands and lifts it to the vault. Meet it: a blow like that can be turned"; the lich's gaze, "Turn your face away". Both are told in time to be answered, 1.2 and 1.4 s before the blow.
- **The mine's scales are as good as the bells:** "the door weighs 9 stone; make the left pan heavier by exactly that"; he lifts the 4 and the 5 from the shelf and lays them in the pan, "The beam levels, the counterweight drops and the door rises."
- **A defeat is a story there:** beaten down by the troll, he wakes at the mouth six hours later: "A charcoal-burner from Fenothas found you and bound your hurts. You owe them for it."
- **The troll waits with his nose to his own locked door,** 0.85 m from who tries the lock, idle, and my player struck the door two hundred times. (DB) **Corrected 24 Dec, eighth session: "the key for locking on takes him through the wall" was not shown and is withdrawn.** No lock key was ever pressed there: the driver took its foe straight from the game's raw list (`_lock_on_candidates`), which comes before any question of sight.
- **Words:** "**The the great cave troll of fenothas delvings** falls"; "You take Coalbiter, 7 cp, **1 tools and blades**"; the mouth says "Go down into Fenothas Delvings" and the notice a second later "You go into the Abandoned Mine near Fenothas". One place, one name. (DB, dungeons)
- **Small:** the room's name is announced each time he crosses the threshold, eleven times for five rooms in one visit; once a visit is enough. "Thora of Bramilmere is asking for you: outside the Flagon" reaches him two floors down among the dead. (dungeons, X)
- He had 29 health left at the end, no bread and no dressing, and was told so only when he pressed the key in the fight ("No food or dressing on your quick bar"). The mouth could say it while he can still turn back. (dungeons, SK)

## 8. Afterwards
- **The unseen wall:** two more rides by day over the same 1.5 km met none. With the second night, 1 of 5 arrivals on horseback at Fenothas, and once of three on foot, set down near by. Rare, then; but whoever meets it stands before nothing for up to half a minute.
- **Words of the places:** on Y's tree the outcomes fit their place already. The manor: "say the family's name aloud, since nobody else will. On the gallery the walking stops." Finding 6 of section 4 is cured there.

## 9. The playtest `claude/pc-playtest3` 31225babf, both arm cures in it: YES
| Asked | Answer |
| --- | --- |
| The first day, by goal and compass alone, title to barrow | **Yes.** The board at seven, "It opens at half past seven", a kept stall, the yard's lessons in an hour and ten minutes; he goes to the crag with his steel sword and has it clear in an hour of his clock with **92 of 100 health**; Maud, then down into the barrow by eleven, sword in hand. No step stuck, 0 script errors. One run |
| `test_q6_lent_arms`, `test_q6_morning_errand` | green, 3 of 3 and 3 of 3 |
| Gaps between arm and trunk, elbow, wrist | **none:** 45 kits, 0.4 cm at most (0.7 this morning, 14 before the cures) |
| Bow and crossbow | 0 degrees off the shot in all nine poses |
| **The crossbow's front hand** (section 1) | **cured:** it lies in the other hand, from all sides (`look8/playtest_arms.jpg`, NOT GPU-verified) |

For the lead's own eye, not against the build: throwing a knife level, he bends back by a good third of a right angle with the knife at his hip; from behind it looks more like dodging than throwing.
**Not played on this sha:** saves (all five moments held on 5ab9c11bf), a cloak, the saddle, another seed.

## 10. The last three plays before the owner is asked: 8e62a8a1b, then c73faba80: YES
Eighth session, evening of 24 December. Trees `claude/cloud-qa-pl6` (8e62a8a1b + drivers) and `claude/cloud-qa-pl7` (c73faba80 + drivers); drivers in `game/tests/qa/pt9/`. Linux, no GPU.

| Asked | Answer |
| --- | --- |
| Five saves: a talk's end (and in the open talk), sword in hand, in the saddle, two rooms down in the barrow, nine in the evening before the Flagon and inside it | **All hold,** by F5/F9 and by title and Continue: place, hour, hands, health, purse, quest, each thing by its id, the horse. Small: after F9 the drawn sword is back at his side; saved inside the Flagon he stands at its door |
| A journey of the published playtest (34a68b2fa), made in that build | **Loads whole,** saves, opens again |
| Another seed's first day | **Seed 3: yes,** title to barrow, 86 health left. **Seed 7: only by waiting** on 8e62a8a1b, see below; **yes** on c73faba80, grain at 08:18, down in the barrow before noon |
| A cloaked hero | Steady; two small faults, below |

**The hungry market (cured).** On seed 7 the errand "Buy at the market" could not be done before 12:45. The town feels hunger and famine, and the rule that sends people to the granary queue took all five stall keepers, who stood in sight twenty metres off while the card said "Nobody keeps a stall just now". By the schedule alone, of 200 seeds in such a town 47 had nobody at any stall the whole morning. One keeper is now kept back: 0 of 200, and the queue is still seen (`test_q9_hungry_market.gd`, red before, green after). **The words are still worth having:** a player who finds four stalls of five empty should be told "The keepers are queuing for bread at the granary". (MQ, X)

**The cloak, by numbers, in the real valley** (the test's limit: the hem moves 45 mm in a frame at most):
| Five seconds of walking | At most in a frame | Frames over the limit |
| --- | --- | --- |
| as it was, flapping (the control) | 240 mm | 91 of 300 |
| now, with nothing at his belt | 29 mm | 0 |
| **now, with the sword and shield he starts with** | **68 mm** | **7** |

1. **What hangs at his belt still jerks the hem outward,** once in a stride or so. `test_cloak_falls` dresses him without arms and cannot see it. (motion)
2. **His heel comes through the hem.** In a brisk walk the boot stands up to 20 cm behind the cloth in its lowest part, in 8 of 23 looks, and it is seen from the player's own side, from behind: `look8/heel_through_cloak.jpg` (brightened, NOT GPU-verified). The cloak's own sums say "short of nothing" at the same moment, so they do not see it either. (motion)
Neither stops the playtest. In the saddle, at a walk and a gallop, nothing of him shows through and nothing jumps.

**Shooting from the saddle.** With a riding saddle he may not, and is told so ("You cannot fight from a riding saddle. Dismount, or buy a war saddle at Harrow's Stable"). With a war saddle the longbow is dead on the aim, standing and riding, level and up, and the sword is raised as it should be.

**The crossbow points 55 degrees past the aim while a longbow hangs on his back,** on foot and mounted alike, its front hand in the air (`look8/crossbow_with_a_bow_on_his_back.jpg`: the longbow above, the crossbow below; NOT GPU-verified). The control: the longbow off the quick bar, 0 degrees, same man, same spot (`pt9/pv_crossbow.gd -- bow=1`). The cause, by the code: `VoxelRig._held_with()` takes the first bow in any socket, the one on his back too, and `_gear_ik` hands that one to `RigAim.turn`. By the same lines a throw and a cast should suffer it as well; not measured. The bolt still flies to the mark, for its way is solved from the lens; what is wrong is what one sees. AUDIT_8's sections 1 and 9 had him with one weapon only, so they could not see it. (weapons)

## 11. The joined open country, `claude/pc-country-pt3` (f389ba79b by day and night, ec5216f17 by day and by picture)
Tree `claude/cloud-qa-country4` (ec5216f17 + drivers). Seed 1, country on. The same tour as section 4: 4.4 km, home to three hamlets and back. 0 script errors in every run.

| Row | This afternoon | Now | Why |
| --- | --- | --- | --- |
| 2, the open country | C | **B-** | It carries him through without a stop or a wall, and alone on the machine without waiting. Still 2 km wide with nowhere far to go |
| 3, scenic places | words A, body D | **words A, body C** | The scenic ones have bodies now, and some are very good. The country's ordinary places have not |

| The ride | section 4 | f389ba79b day / night (three games at once) | **ec5216f17, alone** |
| --- | --- | --- | --- |
| held for missing ground | never | 50 s / 47 s | **never** |
| frames over 100 ms | 480 | 596 / 429 | **18, the worst 0.6 s at (-348, -351)** |
| unseen walls on the road | some | none / none | none |
| health at the lowest | 100 | 100 / 100 | 100 |
| people met | 13 | 20 / 12 | 20 |

**Better.** The lady in lace, the stump with its white threads, the bells on their line, the chamois' cliff, the house that has moved: each is what its card says, seen from thirty steps. Belabrook's road is clear, by rays at four heights, day and night.

**What is left, the worst first** (pictures `look8/country3_places_a.jpg`, `country3_places_b.jpg`; software renderer, NOT GPU-verified: the glaring grass is the renderer's; many are by night, and of those too dark to see I say nothing):
1. **Y's bodies for the ordinary places are not in this tree.** The barrow, the body in the bog and the giant's grave are one and the same mossy boulder; the charcoal burners, the woodcutters, the hunting lodge and the oracle's "cave" are the same hut; the farmstead is still a path with nobody and nothing; at the altar and the tor nothing can be made out. `cloud-y-bodies-country` is what this row waits for. (Y, lead)
2. **Who arrives where the ground is not ready is set down elsewhere after 60 s, up to 500 m away.** Twice of 35 jumps here: bound for (-257, -737), set down at (-252, -252). This machine draws by software and is far slower than any player's, so it may never happen to one; but a save opened out there on a slow disk goes the same way, and he would not know where he is. Please look at the time a load takes in the country on the PC, and say it on the screen when it happens. (perf) *Weighed later the same night: without drawing, the ground came in 1 to 16 s at ten places, so the limit is far off for a machine with a real card.*
3. **The horse is still no faster than the man:** 5.3 m/s over the round, he runs 5.0. (motion)
4. **"A missing person troubles Selomar"** is the news at all six places that have news; this afternoon it was Galormar's shortage. One line for the whole country at any hour. (Y, U)
5. **"hunting and fighting beasts go better"** is what 9 differently named blessings do, 16 times in this round. (Y, SK)
6. **"Only wind, and the creak of rope"** is now what the sacrificial altar says as well; there is no rope. (Y)
7. **At night a family still travels** after nine, and nothing in the dark comes for him: two wolves stood within reach of the road and let him pass. (WE, U)

**Not judged:** three scenic places gave no words when he stood 3 m before them (the bell field, the needle bridge, the basket shop); at the last two something lived there (a tyrant's guard, bats), which may be why. Stops of the horse beside the road just outside the stable: my rider's steering or hers, not known. The far city, the dungeons' mouths and the road posts were not ridden to on this tree.

## 12. Y's first bodies, `claude/cloud-y-bodies-country` 41141e880, by daylight: row 3's bodies C to **B+**
Tree `claude/cloud-qa-bodies2`. Seed 1; all 35 kinds of this country walked up to and used, 0 script errors. Pictures `look8/y_bodies_day.jpg`, `y_bodies_late.jpg` (software renderer, NOT GPU-verified; the glaring grass is the renderer's).

**Join this one next.** It turns the worst row of the country into one of its best. From thirty steps one knows what each is:
- **the hillfort:** banks in rings, a palisade, a gate one walks through (this afternoon: a stump of a tower on the flat);
- **the hunting lodge:** antlers over the gate, a hall behind, a fence for the hounds; **the woodcutters:** sheds, log stacks, the saw-pit's frame;
- **the peat cuttings:** trenches, drying stacks, a hut with smoke and a man at work; **the charcoal burners:** the clamp smoking over the trees;
- **the ruined tower:** a real one, with a door and a room inside; **the spore shrine:** steps under caps that glow; **the hanging tree** with its rope; **the elder tree** hung with offerings; **the tor.**

**When does a body stand?** Without drawing, at ten places: 0 to 2.8 s after its ground. In my first pictures five of them were missing: that was my renderer, not the game. On the PC one look is worth having: does a body appear before the eyes of who gallops up?

**Left:**
1. **Four kinds in this country still have no body of their own:** the barrow (a mound), the sacrificial altar (nothing seen, a slope), the farmstead (nothing at all, "a house, a byre and a yard of hens"), the crypt (a dark mouth in the grass). None of the four is in the body files; the first two are DB's and marked open. The farmstead is the most ordinary thing a traveller expects: I would take it first. (DB, Y)
2. **The straight way in is shut at two:** walking right at the place he stands before the hillfort's bank (16 m short) and the oracle's cave (23 m short) and has to go round to find the gate. Nothing wrong in that, if the path or the words lead him; at the cave I saw no sign of the front. The lodge the same from behind. (CT, DG)
3. The bell field, the needle bridge and the basket shop still give no words 3 m before them, by day too, in two rounds of two. (Y)
