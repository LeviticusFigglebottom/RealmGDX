# The seat of a realm, one a people (cloud CT, the lead's order of 30 December)

**What was there.** Every capital of ten peoples had the same castle ward: 48 by 40 m, four corners, one gate, keep at the back, barracks right,
armourer left, and a palace court beside it. Only the skins differed. **Now** each people has its own seat, laid from bodies that stand already, by the
planner's own step (`SettlementCity`, a compound). The data: `data/themes/fantasy/lands/seats.json`. The reader: `SeatPlan`.

| People | What it is | Its wall | Who rules sits in | The council in | Known from the road by | Bodies still wanted |
| --- | --- | --- | --- | --- | --- | --- |
| hearthfolk | **the Castle**: a keep on its mound, and the whole valley under its windows | 8 corners, 1 gate; 56 x 52 m | concentric castle | council hall | round towers in shingle caps, and one square keep over them | a mound of 4 m under the keep |
| fjordfolk | **the Ring**: four gates, four long houses, and the king's hall where the streets would meet | 12 corners, 4 gates; 60 x 60 m | chief mead hall | stave hall | five roofs one over another, dragons on every gable, inside one perfect circle | a slip for the king's ship under the water gate |
| imperial | **the Praetorium**: a camp that never struck its tents: one straight street, and everything counted | 4 corners, 1 gate; 60 x 56 m | basilica | villa | white walls ruled with a line, square towers at equal steps | the eagle standard on its post before the hall |
| clanfolk | **the Dun**: one wall inside another, and the oldest tower in the middle of them | 10 corners, 1 gate, a second ring inside; 64 x 64 m | broch | roundhouse | rings of dry stone up the crag, a drum of a tower without a window | the way in through the second wall set aside from the first |
| fenfolk | **the Lantern**: a tower in the water with one way to it, and a light in the top all night | 8 corners, 1 gate; 52 x 60 m | eel house | polder hall | a spiral of reed roofs, and at night one lamp higher than the stars on the water | a moat of 6 m, with its bridge that lifts |
| wellfolk | **the Garden**: blind walls to the street, and inside them shade, water and the one who owns both | 4 corners, 1 gate; 60 x 48 m | water court | court house | a blind wall with a crest of points, wind towers at its corners, and one blue dome over all of it | the garden sunk 2 m, with steps to its water |
| steppe riders | **the Wheel**: no wall at all: a ring of felt that could be gone by morning, and has been | no wall; 60 x 60 m | khan tent | yurt great | one great blue tent in the middle of a ring of white ones, and nothing between them and the sky | horse-tail standards, 7 m |
| canopy kin | **the Green Steps**: a hill of four steps that somebody built, green on every ledge, and the court's houses up in the trees round it | 8 corners, 1 gate; 60 x 60 m | ziggurat court | council longhouse | horns over the treetops, and lights at many heights among leaves | bridges between the trees |
| hedgefolk | **the Great Hedge**: no castle: a hedge in rings, one door in each, and a warm hall for whoever finds it | 10 corners, 1 gate, a second ring inside; 68 x 68 m | burrow long | burrow long | a round green hill of leaves, smoke coming out of the middle of it | dead ends between the rings |
| forgefolk | **the Gate**: a hall whose back is the mountain: only a front, and nobody has seen how far it goes in | 4 corners, 1 gate, open at the back; 60 x 44 m | hold hall | vent house | one dark front against the hill, two smokes over it, a red door | the front itself, 24 m of it in the rock, with its bronze door |

![The ten seats from above, great and small: a plan drawn from the data, not a render](seats_plan.png)

![Four seats: fjordfolk, imperial, wellfolk, canopy kin; from the road, inside the gate, from above](seats/four_seats_llvmpipe.jpg)

*Software renderer (llvmpipe), NOT GPU-verified; the seat alone on a flat green, by `tools/seat_look.gd`: no terrain, no town, nobody there. The arms are made-up ones.*
What the pictures found, and is cured: corner towers stood inside the gate's own towers (SE9 sees it now); the imperial barracks were northern timber houses; the
stepped court DG drew for the canopy kin stood in the wellfolk's garden. Still to be seen: the imperial granary is a timber house, there is no other form of it;
`flat` ground hides the height a castle would have on its hill.

## Where a small realm's ruler sits

Most realms a journey walks through are small: a colony's or a free city's ruler sits in a town or a village. There the same people's **small seat** stands:
hall, guard and store in one ring, some 32 to 38 m across (`small` in the same file). Which place is a seat is the Chronicle's word: `SettlementPlanner.facts_from`
writes `seat: true` for the capital of a living realm into the facts a journey keeps, so a country is laid the same at every opening. When a realm later moves its
capital the walls stay where they are, as walls do; the court itself (`TownCourt`, branch `claude/cloud-ct-court`) goes by who rules today.

How often one is met (`tools/seat_count.gd`; the near country of New Journey as it stands, four seeds a preset: 1, 2, 3, 5):

| Preset | Journeys that walk to a capital | Journeys whose home is one | Those walked to, by size |
| --- | --- | --- | --- |
| frontier_colonies | 3 of 4 | 2 | 2 towns, 4 villages |
| free_cities | 3 of 4 | 4 | 3 cities, 1 village |
| shattered_provinces | 3 of 4 | 4 | 2 cities, 1 village |
| old_empire | 1 of 4 | 2 | 1 city |
| daggerfall_classic | 1 of 4 | 4 | 1 village |
| dark_age | 0 of 4 | 4 | none |

So the small seat is met as often as the great one, and home itself (Belorgard, whose houses stand as they stand) is a seat in 20 of 24.

## For WORLDGEN: how it comes into number 5
- One line where the rules of the number are made (`SettlementPlanner.towned_rules`): `r = SeatPlan.laid_over(r)`. Without it nothing changes: older
  numbers have no key `seats` in their rules.
- It is laid in a place of tier `capital`, and in any other from a village up whose facts say `seat` (a city or metropolis the great one, a town or village the small), instead of the compounds `castle` and `palace_court`; what the plan names of palace, citadel and keep stands in
  the seat or nowhere. Walls, gates and towers go through your `wall_swap`, so each ring is built of its people's own wall.
- `rec["compounds"]` has a row `{id: "seat", rect, rot, y, seat: people, serves: {rule, council, guard, holy, store: building id}, gates: [[pos, dir]],
  arms: [[pos, quarter turns]]}`. At `arms` the realm's banner is to hang; the land it looks for is `land`, best first.
- What stands round it is your layout, by `TOWNS_PLAN.md` section 3; `quarters.json` `sizes.seat` says which quarters. `approach` is what the street from
  the old town up to its gate is like.
- `sizes.city` and `sizes.seat` have `must: [["academy"]]`, `must_in: [temple, old_core]` (the lead, 25 December). `PlaceWorks` raises it wherever the
  rules have quarters.

## What a player does there: the ruler's court (branch `claude/cloud-ct-court`)
People on the road have long sent a stranger to the seat of the realm with his plea; there was nothing there for him. Now the hall of whichever walked place is
a capital **today** has the row "Go up to the court of ...": in a country with seats the seat's own hall, in today's country the town's hall.
- **The day there:** who rules, the tax, with whom there is war or a pact, whether the treasury is low; two to four lines, each one the Chronicle's.
- **The clerk** strikes out what is posted on his name, for its price (`ValleyLaw.pay_posted`); the row is there only when something is.
- **A letter of safe conduct:** eight days' toll, good for thirty; the guards at that realm's border let him in without paying, in war too
  (`RealmCollectors._waiver`). Refused while the watch there wants him, with an empty purse, or where no toll is asked; the button says which.
- **At home**, where Belorgard is the capital, the realm's hall has the letter among its rows.
- Shut at night and on the day of rest, like the house it is in. If the realm moves its capital, the court goes with it.
Proof: `test_town_court` (pure) and `test_town_court_live` (from New Journey by keys: the card, the letter, the purse, the border's quote, F5 and F9).

## Where no capital is in reach: the governor's court (branch `claude/cloud-ct-governor`)
Order of the lead, 30 December, 16:30 UTC. WORLDGEN's record says `ruled_by`: "realm" or "governor"; for a governor the small seat is laid, in a city too.
- **Who:** the Chronicle appoints a governor to every province; the one of this province sits here, by name. It often is not filled (in both journeys
  walked, the Chronicle had appointed nobody); then one of the realm's own notables of that province stands in, a noble before an official, merchant or
  scholar, and is called so: "stands in for the governor". If there is none, the table is empty and the words say so. Nobody is invented. If the place becomes a capital, the ruler's court is there from that day.
- **One name** everywhere, "The governor's court of ...": the row in the hall, the page, the journal, the map (`TownCourt.title_of`, nothing else makes it).
- **What a governor may:** hear the neighbours' quarrels before the door from ten to two, strike out fines, write the letter for the border, all in the
  ruler's name. **What not:** land, an office, a pardon for blood. The governor says so, and names the capital, that it is far off, and the road there.
- **The hall:** on the wall that faces whoever comes in, the ruler's picture and the realm's arms (`GovernorWall`; another ruler, another picture). No seat
  of ours has a throne or a crown in it. `seats/governor_wall_llvmpipe.jpg` shows four of each (llvmpipe, NOT GPU-verified). The banners before the seat are the realm's, as at a capital.
- **The keepers:** "... is governor here, and rules for ...". What people think of the ruler, and the law, stay the ruler's.
**How often:** in 4 of 17 journeys planned (Old Empire and Dark Age); the others have a true capital in reach.
Proof: `test_town_court` CO6, CO7 (planted: a court told as the ruler's), `test_town_governor` by keys (planted: a governor who passes for the ruler).

## Checks
- `tools/town_life/seats_lint.py` (S01 to S10, in the data CI): ground, wall, street, gates, who serves, no two alike; each with a planted fault.
- `test_seats` (SE1 to SE7, four parts; `small=1` for the small ones): ten capitals laid by the planner; one walks from the gate to every door, and in by the gates alone.
- What it does not prove: that a seat fits on every ground. Where no yard within 110 m of the middle holds it at 6 m of relief, the place is laid without
  one and `misses` says `compound_seat`.

## For the PC to photograph
With number 5 (`REALM_COUNTRY=towns`), a capital of each people, from the gate at 11:00 and from 250 m on the road in at 17:00: does one know whose it is
by its outline alone? Then its small one in a village or a town of `frontier_colonies` (most of its realms have one place).
