# The peoples' building forms: what is to be built

Sketches in numbers, so that building can start at once. A form is not the pitched house in other colours: it has the plan, roof and
outline of its people (`docs/CULTURES.md` 7.4) and it shows from outside what is done in it. Every form follows the contract of
`CultureForms.grow` (front to +Z, a doorway at least 1 m by 1.9 m, a floor to walk on), one voxel is 1/16 m.

Rules for all of them
- **Purpose.** Only kinds with a keeper: the 49 of CT's list (`data/themes/fantasy/towns/kinds`, branch `cloud-ct-walked`). The
  last table says which building stands for which; a kind without a building or a building without a kind is a fault (a test
  compares the two lists, planted: one of each).
- **Told apart by outline.** Test: black outlines at 60 m from the front and the side. Two forms of one people, or one kind of two
  peoples, may share at most 80 % of their outline; planted: today's shared pitched body fails.
- **Work is seen.** Each has at least one sign of its work outside, in the size given; no lettering.
- **Inside.** The room by the room table; the keeper has a place to stand, a customer room to turn (1.2 m).
- **Used.** Worn threshold and a trodden line to the counter; a bench or wall to sit on where people wait; a hearth for winter or
  shade for summer, by the people's country. New and empty is a fault in the picture.
- **Whimsical, never cartoony** (hedgefolk above all): old thatch grown soft, moss, a bent chimney. No mushrooms, no hats.
- Sizes are width x depth x height in metres. "Now" names what is used today; "shared" is the one pitched body.

### The floor where something is decided (proposed to CT and MQ; not agreed yet)

Council hall, court, market hall (or ring) and exchange each keep these spots free, handed out by the form in its `meta` so that nobody
measures them again. Metres, on one level, nothing standing in them.

| Spot | Size | Rule |
|---|---|---|
| `speakers` | 2 to 4 places of 0.9 x 0.9 in an arc, 1.5 to 2.5 from its middle | face each other and the hearers |
| `judge` | 1.2 x 1.2, a step up at most | sees all speakers |
| `hearers` | at least 8 places of 0.7 x 0.7, benches or standing | behind the speakers, never in the way in |
| `player_listen` | 1.2 x 1.2, 3 to 5 from the speakers | on the way in: reached without crossing the floor, sees every speaker's face |
| `player_step_in` | 1.2 x 1.2 at the edge of the arc | at most 3 steps from `player_listen`, clear line between |
| way | 1.4 wide from door to `player_listen` | stays free when all places are taken |

Bodies are therefore measured inside: the smallest council hall needs 7 x 6 clear. Test: every place filled, a walker goes from the
door to both of the player's spots; planted: a bench in the way.

## 1. First: market hall, manor, watch house, warehouse

| People | Market hall | Manor | Watch house | Warehouse |
|---|---|---|---|---|
| hearthfolk | 10 x 7 x 7.5: open below on 8 oak posts, room with 5 windows above, half-hipped thatch, bell cote | 12 x 9 x 8.5: hall and two cross gables, great chimney, porch | 5 x 5 x 8: stone foot, jettied guard room, brazier on the roof walk | 11 x 7 x 7: tall double doors, hoist beam in the gable, small high windows |
| fjordfolk | 12 x 6 x 6: bowed roof without walls on 10 carved posts, beast heads | 16 x 7 x 7: three-aisled hall, turf to the ground at the back, two side rooms | 4 x 4 x 9: log frame open at the top, beacon basket, ladder | naust, longer: 14 x 6 x 6, boat doors to water or street, drying racks along it |
| imperial | 14 x 11 x 6: colonnade on four sides round a court, weighing table in it | villa, two courts: 18 x 14 x 6, tower room 9 high | 7 x 7 x 6: walled yard, arch, corner turret, standard | 14 x 8 x 6: three barrel vaults side by side, buttresses, slit vents |
| clanfolk | 11 x 9 x 5: ring of drystone, roped thatch over the ring only, open middle | broch with a wing: drum 9 across, 10 high, blackhouse 10 x 5 against it | 5 x 5 x 7: half-broch open to the town, horn on a post | 13 x 6 x 4.5: three blackhouses wall to wall, one door each |
| fenfolk | 13 x 7 x 7: deck on piles, reed roof, open sides, ladders and boat rings | 13 x 9 x 10: two tall houses, stepped gables, a bridge between them | 4 x 4 x 10: tarred hut on four raking piles, lamp for boats | 9 x 7 x 11: narrow, four floors, hatch over hatch, hoist, brick with stepped gable |
| wellfolk | covered bazaar (stands), a second dome and two wind scoops added | court house, larger: 14 x 13 x 6, garden court with a pool, lattice balcony | 5 x 5 x 8: tapering mud tower, projecting beam ends, shade cloth on top | 11 x 9 x 6: blind walls, one deep gate, roof of eight low domes |
| steppe riders | **a market ring**: 14 across, 4.5 high: 9 awnings of hide and felt on poles round an open trampled middle, a horse-tail standard 7 high; no roof over all | yurt_great with two yurts laced to it by felt passages: 16 x 11 x 5.5, wind screen before the door | **a watch cart**: 3 x 5 x 7: platform on wheels, railed, drum and signal mirror, ladder | 9 x 7 x 3.5: four covered wagons drawn up in a square, poles across, bales under hides |
| canopy kin | 13 x 9 x 7: raised deck, three saddle roofs one above another, no walls, basket hoists | 13 x 11 x 12: three saddle houses at three heights, joined by stair and bridge | 4 x 4 x 13: nest in a living tree, rope ladder, shell horn | 8 x 6 x 8: round granary-like body on 6 legs with rat discs, one hatch, palm roof |
| hedgefolk | 12 x 10 x 5: a hollow between two mounds, roofed with a bent willow frame and thatch, round stalls | burrow_long, two storeys in one hill: 15 x 10 x 6, 7 round windows, five chimneys, garden | 4 x 4 x 7: look-out on an old oak stump, thatch grown soft and heavy with moss, bent chimney, bell on a pole | 12 x 8 x 4: three round barrel doors in one long mound, cart ramp |
| forgefolk | 13 x 10 x 7: cut into the slope, six square pillars, slab roof, light well | 14 x 11 x 8: stepped front of three terraces, bronze doors, twin vents | 5 x 5 x 7: battered basalt block, slit on each side, fire bowl | 12 x 9 x 6: two round-headed vaults with rails out of the door, crane arm |

## 2. The great ones, by which a town is known from afar

| People | Council hall or court | Temple citadel | Arena | Theatre |
|---|---|---|---|---|
| hearthfolk | 12 x 9 x 11: hall over an open undercroft, clock-less tower with bell, outside stair where verdicts are read | 14 x 18 x 22: nave, crossing tower, cloister | 20 x 16 x 4: earth banks with plank seats, painted rails | 13 x 13 x 9: eight-sided, open middle, two galleries |
| fjordfolk | thing-stead: 18 across: ring of 12 stones and a log hall 11 x 6 x 8 on its north side | stave_hall raised: 12 x 15 x 19, five roofs, cloister walk | 18 x 14 x 3: holm: roped square on a mound between two pools | 14 x 9 x 6: bank of turf seats before a ship's prow as stage |
| imperial | basilica: 13 x 20 x 11: high nave, two aisles, apse with the judge's seat | podium temple on a terrace 20 x 26, 14 high, ramps on two sides | 32 x 26 x 9: two rings of arches, sand, gates at both ends | 24 x 18 x 8: half round of stone steps, columned stage wall |
| clanfolk | 14 across, 6 high: great roundhouse, carved ring of seats, open door to the four winds | broch 11 across, 14 high, in a ring of standing stones | 18 x 14 x 2: natural hollow with drystone terraces, caber post | 12 x 12 x 5: roundhouse without a front, story-fire in the middle |
| fenfolk | 12 x 9 x 14: brick, stepped gable, lantern on the ridge, landing stage at the door | eel_house raised: 11 x 12 x 17 over water, spiral of reed roofs | 16 x 12 x 5: moored rafts round a floating ring (pole fights) | 14 x 8 x 7: barge stage, stands on piles, painted sail as curtain |
| wellfolk | 14 x 13 x 9: open vaulted hall (iwan) 8 high facing a court with a well | dome_temple with two slender towers 20 high, 20 x 18 | 22 x 18 x 5: sunk below the ground, mud steps, shade sails | 14 x 12 x 8: half dome as a shell behind a stage, cushions on steps |
| steppe riders | khan_tent with a ring of 8 seats outside, 16 x 14 x 8, two rows of standards | sky altar: cairn 9 across, 6 high, blue cloths on ropes to 12 posts, white yurt beside it | racing ring: 40 x 24: ropes and flags, judge's cart; open ground, nothing roofed | 12 x 10 x 5: half ring of felt walls round a fire, singer's dais on a cart |
| canopy kin | 14 x 10 x 12: long saddle roof without walls on one deck, elders' ladder, slit drum 3 m long | spirit_house ladder: three spirit houses up a stair 14 high round a great tree | 16 x 14 x 8: round platform with net floor, stands in the trees about it | 12 x 10 x 9: terrace seats up a slope, shadow screen 6 x 4 |
| hedgefolk | 14 x 10 x 6: round table hall under one mound, twelve round windows, oak on top | grove_sanctuary with a living hall: 16 across, 10 high, 12 bent trees grown together | 16 x 12 x 3: bowls and wrestling green, hedge as wall, benches | 12 x 10 x 6: hollow with grass steps, stage in a split old stump |
| forgefolk | 14 x 13 x 9: hall cut in the slope, 8 pillars, oath anvil in the middle, bronze doors 5 high | hold_hall with a lava-lit nave, 15 x 20 x 13, two chimneys 18 high | 20 x 18 x 7: shaft with three ledges, lift chains | 13 x 12 x 7: half round cut in rock, gong and moving iron figures |

## 3. Gaol, barracks, exchange

One idea a people, the sizes of a manor's half (8 x 7) for the gaol, a manor's (12 x 9) for the barracks, a market hall's for the exchange.

| People | Gaol | Barracks | Exchange |
|---|---|---|---|
| hearthfolk | stone cellar with a timber floor over it, one barred window at foot height | two rows of bunks round a drill yard, weapon racks under the eaves | arcade of 4 arches, tally board, scales on a chain |
| fjordfolk | pit under a log lid within a fence | hall of 24 shields, boat before the door | ship's hull upturned as roof, open sides |
| imperial | tower with one door on the first floor | four wings round a square, gate with standard | colonnade in a half ring, floor map in stone |
| clanfolk | dun: ring wall without a roof, 4 high | four roundhouses in one wall | long table of slate under roped thatch |
| fenfolk | cage hut on piles, plank taken in at night | long reed house over a boat shed | brick gable house with three hatches and a jetty |
| wellfolk | well-shaft cells round a sunk court | mud fort 14 square, four round corners | iwan with bankers' niches, carpets |
| steppe riders | iron-bound cart with bars, chained to a post | 6 yurts in a ring, horse lines inside | ring of carpets under one great awning, scales on a lance |
| canopy kin | platform in a lone tree, ladder on a rope | long house on legs, spears as railing | three decks, rope lines with tally knots |
| hedgefolk | the old badger hole: round iron door in a mound | burrow row with practice butts | a great hollow oak, 5 across inside, the counter built round its heart, tally marks cut in the bark |
| forgefolk | cut cell behind a hanging stone | cut hall with stone bunks, armour on pillars | vault front with bronze scale 3 m wide |

## 4. Workshops: a people's own house, and what the trade adds

No new bodies. The workshop stands in one of its people's homes (`homes`, wealth 1 to 2), opened to the yard; the trade brings a
**sign**, a **yard** and **tools**, thirteen sets, built once and dressed in the people's materials (post, hide, stone or bamboo).

| Trade (CT kind) | Sign over the street | Yard | Tools seen |
|---|---|---|---|
| goldsmith | gilt cup 0.6 | none; barred window 1.2 | small forge, bench, scales |
| weaver, tailor | shuttle; cloth on a pole | 3 lines of cloth 5 m | upright loom 2 x 2 |
| dyeworks | three coloured skeins | 6 vats 1.2 across, dyed ground | paddles, drying frame |
| bowyer | strung bow 1.6 | butt at 14 m, staves seasoning | shaving horse |
| brewery | bush on a pole | barrels in threes, trough | mash tun 1.8, copper with smoke |
| glassblower | green ball | sand heap, cullet | round furnace 2 m, always lit |
| butcher | ox head | hooks, chopping block, gutter | hanging sides |
| apothecary, alchemist | mortar 0.7 | herb beds 3 x 1 | still, jars on shelves |
| printer (library's copying desk) | open book | sheets on lines | press 1.6 high |
| cooper | hoop 1 m | staves stacked in rings | barrel over a fire |
| tanner | stretched hide | 4 pits, downwind | beam, scraper, racks |
| potter | jug | kiln 2.2, shards | wheel, shelves of bowls |
| smith, armourer | anvil; helm | trough, scrap, horse ring | forge with hood, bellows |

## 5. The great places

- **City of 250 houses, districts.** Seven at most, each told by three things: its house row, its ground, its landmark. Market (market
  hall, exchange), temple, noble (manors behind walls), craft (yards; smoke, downwind), low town (narrow, washing lines), docks
  (warehouses, wharf), garrison (barracks, gaol). Every district has one reason to go there at each hour of the day (CT's kinds).
- **Castle, or what a people has instead.** hearthfolk castle on its mound; fjordfolk ring fort with four gates and boat slip;
  imperial camp-fortress with a straight street; clanfolk triple-walled dun on a crag; fenfolk moated tower reached by one causeway;
  wellfolk citadel with a sunk garden; steppe riders the khan's camp, a wheel of 40 yurts and wagons that can move (the Chronicle
  says when); canopy kin a fortress of seven trees; hedgefolk no castle: the Great Hedge, a maze 60 m across with the hall in it;
  forgefolk the Gate, a mountain front 24 high with one door. At least 60 x 50 m where the ground gives it.
- **Harbour** by water: fjordfolk slips and nausts; imperial stone mole and lighthouse; fenfolk canals through the town; wellfolk
  steps down to the water and lateen boats; hearthfolk plank quay and crane; the others a landing of their own building.
- **Walls** by outline: hearthfolk stone with timber hoards; fjordfolk earth and stakes; imperial ashlar (stands); clanfolk drystone,
  stepped; fenfolk water and a lifting bridge; wellfolk rounded mud with beam ends; steppe riders wagon ring and trench; canopy kin
  thorn fence with tree towers; hedgefolk living hedge 5 m; forgefolk cut rock and bronze gate. Each with its gate: 4 m clear for a
  horse and a cart (`test_ways_ridden` goes through every one).

- **Goblins** (`goblin_warren`) get no eleven halls. What shows above ground follows the same thought: a warren is what others have lost.
  Leaning mouths dug into a bank, roofed with stolen doors, sails and slates, spiked fence, hanging cages, and in the middle the loot
  heap, which is their market, their court and their throne; it grows with what they rob.

## 6. Which building stands for which kind

`academy` library or monastery; `bank`, `money_changer`, `pawnbroker` exchange; `barracks`, `guard_tower`, `gatehouse` watch house and
the wall's gate; `town_hall` council hall; `courthouse` court (one house with the council in towns, its own in cities); `gaol` gaol
and lockup; `noble_house` manor; `market_hall`, `general_shop`, `cookshop` market hall and shop houses; `warehouse`, `wharf`,
`shipyard` warehouse and harbour; `arena`, `theatre`, `gaming_house` theirs, the last a tavern; `temple`, `churchyard`, `hospital`
temple and almshouse; `guildhall` guildhall or moot hall; the trades (`tannery` with them), section 4.

These keep the building CT's list names for them and need their people's form after batch 4: `inn`, `tavern` (most have one: town_cultures
"swap"), `stable` (posting house, barn), `bakery`, `bathhouse`, `mill` (water or wind), `sawmill`, `charcoal_burner`, `quarry`,
`saltworks`, `lighthouse`, `slum_lodging` (tenement, shanty).

Buildings with no kind of their own today: **toll house** (the gatehouse's keeper), **gallows and scaffold** (the courthouse's, no
inside), **covered bazaar** (the market hall's), **shepherd's fold**.

## 7. Order and size of the work

| Batch | New bodies |
|---|---|
| 1 market hall, manor, watch house, warehouse | 40, two of them (bazaar, naust) grown from what stands |
| 2 council or court, temple citadel, arena, theatre | 40 |
| 3 gaol, barracks, exchange | 30 |
| 4 thirteen trade sets | 13 sets in ten materials |

Order of peoples (lead, 22 December): **hearthfolk** first, all four of batch 1, because every player meets them first; then the
**steppe riders**, because they prove that a people is no costume. One batch is shown a people at a time: all four side by side, noon and dusk, before the next people begins. Memory first: with the
houses let go by distance (`claude/prod-worldgen-near`), more kinds cost disk, not memory; the first journey's growing time rises
with every kind and is measured with each batch.
