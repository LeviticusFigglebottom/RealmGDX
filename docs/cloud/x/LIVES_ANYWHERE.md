# Every one of the seven lives, begun in any town

X, 1 January. The lead's order of today; read with Z's `REACH.md` and WORLDGEN's `HOME_ANYWHERE.md`. **From reading the code of `claude/cloud-x-morning` 42ceb8f980; nothing here has been run.** Marked [I]: inferred.

## Two facts that shape it
- `active_settlement_id` follows his feet (`valley_economy_binding.gd` 474). The caller, the facts and the spouse's evening already read the right town, once he stands in it.
- The menu's `settlement_id` is also the hub and the seed of the country's plan (`journey_places.gd` 113, `valley_session.gd` 969). Another town's id there would plan another country. So home needs a key of its own.

## What ties a life to Belorgard
| What | Where | What is there for another town | Size | Lives |
|---|---|---|---|---|
| who is listed on the page | `main_menu.gd` 2892, 2946, 2998 | `takeover_everyone(ch, sid, slot)` takes any town; `choose_takeover` moves the hub with it and must not | small | all |
| joining | `main_menu.gd` 1235 to 1263 | join with the town's id, keep the hub's in the start's config | small | all |
| arriving | `valley_arrival.gd` `_stand` | cured on `cloud-z-p4-reach` | take it | all |
| the beginning waits for Belorgard's people and houses | `valley_own_life.gd` `_begin` | wait till he stands in the home town and its crowd is there | small | all |
| he and whoever calls walk the street a second time | `settlement_crowd.gd` 261 | nothing found that hides one of the cast | new, small | all |
| a house | `own_life.json` `house` | one to three houses a place can be given, with room, bed and chest (`valley_homes_country.gd` 33) | small | noble, ruler |
| a shop | `town_own.gd` 711 (`towns()[0]`) | the same function with the home town's list | small | merchant, craft |
| the mare | `valley_mounts.gd` 1233 | `put_up` at the town's stable | small, HomePlace | noble, ruler, merchant |
| where he wakes | `TownDuty._spot` | HomePlace's places; a shop has its own door | HomePlace | beggar, guard, priest |
| the day's work | `town_duty.gd`, `towns/duty.json` | master out of the crowd's cast; the country's talk never asks for a duty | new piece, HomePlace | guard |
| the matter | `valley_quest_board.gd` `notices` | the town's own matter (`ValleyHamlets.enter`, one for each of the seven trades). Not Belorgard's stories, errands or pleas: they meet there | small | all |
| neighbours know him | `valley_opening.gd` 83 | today Belorgard would know him; the same call in `SettlementTalk.book` | small | all |
| the spouse's evening | `town_kin.gd` 293 | home's place and square | HomePlace | whoever is wed |
| the goal line | `valley_first_hour.gd` 706 | `ValleyHamlets.free_goal` | one line (QUESTS) | noble, beggar, ruler, priest |

Works as it is: whoever comes to him and the talk with them (placed people are reached anywhere), `_caller`, `TownFolk.raise`.

## The order
1. **The craftsman.** No house, horse, duty or anchor: he needs his shop, and every town has them. Steps: the page lists that town's artisans; joining keeps the hub; `journey.home`; the waiting; `start_shop` of the home town; the matter is the town's own; no twin in the street; the neighbours know him. Not in a hamlet without a shop of his kind.
2. **The merchant:** the same and the mare. 3. **Noble and ruler:** the house. 4. **Beggar and priest:** the place to wake. 5. **The guard:** his work, the largest piece.
Until a life is done for another town, the page does not offer it there.

## What I need from WORLDGEN's `HomePlace`, beyond the fields fixed in HOME_ANYWHERE
1. **Where home is kept:** `journey.home`, the settlement's id as a String (64 bits), absent for the basin; and an answer from the id alone, before he has arrived and before the town has its people. Never out of `active_settlement_id`, which moves.
2. `sid` ("s<id>" or "valley") and `hamlet_id`, which `start.place` and the villages' book use.
3. `arrival`, and for every role a point on the ground outside the door where somebody can stand, with its height; and whether `dir` points out.
4. Places for those without a house: where alms are given, the `well`, and three to six points of a round for the guard. What stands for `gate` where there is no wall.
5. **The same roles for the basin,** so that there is one way and not two.
6. For a role that trades, its business id, so that the card and the shop name the same house.
7. Who works there comes from the living crowd's cast: `SettlementServices.cast_of` leaves out the notables, and names could differ.
