# DG hamlet: three houses and a hearth become a place

Branch `claude/cloud-dg-hamlet`. Linux headless only: no frame has been seen. **`chronicle/` changed: the PC must rebuild the DLLs**, or no place can be founded (the card then says the realm's roll has no blank leaf, and nothing else changes).

## What the player does
1. He builds (lane DG build). When a house stands near a hearth, **E at the hearth** opens its card. Until three stand within 45 m, it says what is missing. Lane N's finished house counts as one.
2. With three he **names the place**: four proposals, four others for the asking, or a name he writes himself. It must be 60 m or more from the middle of a town.
3. The place is empty. The card says what people look for: a house with a bed that is not his own, 20 days of food in the store, safety, a road within a hundred paces. He carries grain or meat from his pack into the store.
4. **Households come, one at a time**, at least six days apart, out of the towns its roads lead to, and he is told who, from where and why: hunger, a burnt house, a war, a levy, fear, sickness, land of their own, or a good word about him.
5. By day they work round the houses, in the evening they sit at the fire, by night they are in. He can ask what brought them and how they live. Each month a few coppers of ground rent lie under the hearthstone.
6. The realm levies on them. Whoever robs caravans robs them too, and sometimes somebody dies. Towns whose notables think well of him send food when they go hungry or were robbed.
7. When the hearth is cold, the store empty or the nights bad, they leave one household at a time, and say why. When the last has gone, he may found another place.
Every such event is a toast, a line in his journal and an entry in the Chronicle; the next town's people hear of it and call it by its name.

## Which layer owns what
| Layer | Owns |
| --- | --- |
| Chronicle, `chronicle/src/places.cpp`, SIM_CONTRACT 20.19 | The place as an ordinary settlement at the end of `SETL`: realm, store, people, levy, wars, fires, demography come from the code every town uses. Only here: founding, who comes or goes and why, its safety, raids, help. Op `OP_P_PLACE`, optional chunk `PLCE`, events 107 to 112 |
| `game/scenes/valley/dg/valley_hamlet.gd` | Counting what stands (one function, `standing()`, reads the builders), the card, telling the news, the rent |
| `valley_hamlet_people.gd`, `_save.gd`, `_name_box.gd` | The people seen and spoken to; the hearth's spot (`TRVL`, `valley_hamlet`); the line for a name |
| `data/ai/player_hamlet.json` | Every number and word |
No schema knob: a world where nobody founded a place never runs this code. Small marked lines elsewhere: `living_valley`, `valley_session`, `valley_economy_binding`, `valley_talk`, `valley_deeds` (town talk), `region_plan_inputs` (a founded place is no planned town), `save_game` and `envelope.py` (`PLCE`).
The proposals to lanes N and PR are in their inboxes; no answer read yet.

## The raid seen
**`chronicle/` changed: rebuild the DLLs.** `ValleyHamletRaid`. When the Chronicle says that robbers or soldiers fell on the place, they are still there for nine hours of the game's clock:
the Chronicle's raids fall at midnight, so whoever slept the night at home still meets them in the morning.
Whoever is within 70 m of the hearth in that time meets them: two men and one more for every six people, six at most, of the encounters' own bodies, arms and brains
(`spawn_battle_fighter`), off the road. All but one go to the store and carry; the third or later one holds a torch to a house that is not the player's own. They turn on whoever comes near.
- A carrier who falls or runs leaves his share. The share kept goes to the Chronicle once (`OP_P_PLACE` action `answer 5`, event `EK_PLACE_HELD 112`, both appended): the food is in the store
  again, the place feels safer, the towns hear of it.
- Nobody there, or nobody stopped: the raid stays as the Chronicle told it. The dead stay dead either way.
- A journey saved in the middle of a raid finds them still there.

## In work (lane DG perils, branch `claude/cloud-dg-perils`)
Done in code, **not yet run**: 1. a fire of the place seen (`valley_hamlet_fire.gd`, his own bucket in `valley_works_fire.gd`, suite `test_dg_perils_fire_e2e`); 2. beasts met
(`valley_hamlet_raid.gd` `_beasts_come`, `spawn_battle_beast` in the encounters: a pack of its own).
Next, in order: run and mend 1; a suite for 2 (`test_dg_perils_beasts_e2e`); 3. the dead of a raid lie there and are buried (a part of the ways beside `earth_ways_grave.gd`);
4. fit settlers fight (`spawn_battle_fighter`, side "a", `battle_rows_fn` as `ValleyBattle.rows_for`); then this page and `docs/SAVES.md`.
Traps: `RegionPager.FAR_STEP` was gone after the last merge and `valley_earth.gd` did not compile (mended here). Settlers' names go by their place in the household's list: when the
Chronicle takes a dead one out, those after him would change names. `ValleyPlaces` moves the wood's own pack every half hour: the place's pack must stay apart from it.

## Proofs
| Suite | Result | What |
|---|---|---|
| `test_dg_hamlet_unit`, `test_dg_hamlet_e2e` | 16 of 16, 32 of 32 | the place founded, settled, taxed, talked of, saved and left |
| `test_dg_alive_raid_e2e` | 14 of 14 | two raids of the Chronicle's own deciding (world setup's raid rate at its highest): met, saved in the middle, let go, beaten off, the store in the Chronicle to the unit, the torch |
| `chronicle/tests/places.sh` | all, 23 planted faults caught | the realm's side, `answer` among it |
| `chronicle/tests/goldens.sh`, `goldens_long.sh` | 6 of 6, 18 of 18 | a world without a player's place is what it was |

## Not proved, or not there
- No frame: how the people look, whether tools sit in their hands, the name box, the card's length.
- A fire or a siege of the place is told, not seen. Beasts that raid it are told, not met. The place's own watch and defence are a fence (it halves the raids).
- In the raid suite the men are struck down by the encounters' rule for a player's blow, called by the test, not by a hand on a key; the days pass by the clock's own call, not by sleeping.
- Soldiers' raids (a hostile host near) use the same code with other kit and words; none came in the suite's two raids.
- The settlers hide in a raid; they do not fight, and whoever the Chronicle says died in it lies nowhere to be seen.
- Beaten men drop their loot (the encounters' own); the food they carried is not a thing in the grass, it is back in the store.
- The people walk round houses, not round trees, fences or each other. At most 14 are drawn.
- The store counts food only. Settlers do not trade with him, cannot be hired, and do not build.
- The e2e uses a stand-in for ValleyWorks' records and puts the grain into the pack itself. Bricks laid by key, then this, is the bot's walk (brief item 7).
- Region pages: the spot is measured from the nearest town of the page; never run on one.
- The balance of the realm layer over centuries with a player's place in it: 20 years on one seed only.

## The PC must look at
1. Rebuild the `chronicle` DLLs (debug and release).
2. The hearth's card at 1080p and with large text, and the name box with a pad (proposals need no keyboard).
3. The place at noon, at dusk and at night with two households in it.

## On joining with `cloud-dg-build`
Both sides are kept in `docs/SAVES.md` and `valley_session.gd` (neighbouring lines). At a hearth both parts offer E: the place's card is asked first and has a row for the fire. `test_dg_hamlet_unit` gate JOIN then runs by itself on the real records.
