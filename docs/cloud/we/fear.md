# Nobody runs from a beast: the road's half

Branch `claude/cloud-we-fear`, on CREATURES' `prod-creatures-b13` 6e7ac136a0. The lead's order of 31 December, 19:22 ET; lane U does the people of villages and towns with the same file. Picture: `fear.jpg` (a carter startled, then running with the mule; llvmpipe, NOT GPU-verified, the plants' colours are the software renderer's).

## Tried first, as it was (`tests/we/we_fear_try.gd`, a wolf raised 10 m from them)
| Hour | Who | What they did in 20 s |
| --- | --- | --- |
| 10:00 | monks, pilgrims | strolled on; the pilgrims passed it at 2.4 m |
| 18:30 | pilgrims, monks | strolled on |
| 23:00 | a carter and a pedlar at their fires | sat on, the wolf 9 to 10 m off |

So it was true, by day and by night, and at the camp fires too.

## The rule (`game/world/wild/beast_fear.gd`, numbers in `data/surfacing/beast_fear.json`)
- **Who notices:** one that sees a beast within 25 m (less by what fog and dark leave of sight, and never through a house or a hill), or hears it within 9 m whatever stands between. A beast counts when it hunts, warns, eats or walks its round; not one asleep in its lair, not a deer or a dog.
- **What they do:** startled 0.8 s, turned to it; then most run, to a door within 45 m if one is in sight that does not lead past the beast, else along the road away from it. Watch, levy, hunters and the Chronicle's caravans stand and face it. A cart does not turn on the spot: it is driven on, or held. A child goes with its elder.
- **When it is over:** nothing within 45 m for 12 s. Then they go on from where they are. A lantern goes out 32 m away from the beast, not before.
- **Told:** once for each beast ("Travellers flee down the mill road: a wolf."), the road thins there as after any danger, and the rumours have it ("travellers ran from trouble at ..."). `BeastFear.hears` tells whoever asks that somebody got away, for U's tale in the next place.

## Who asks it now
| Who | How | Saved |
| --- | --- | --- |
| the road's parties (`RoadLife`) | the flight is the saved delta it always had, with a turn and the minutes it cost | yes, F5 and F9 in the middle of it |
| Belorgard's own road traffic (`RoadTraffic`), the country's travellers (`RoadsideTravellerView`) | the time they lose (`RoadFright`) | no, as nothing of theirs is |
| whoever stands on the road for him (`WildEncounters`) | they run, and the meeting is over; not while he has their card open; highwaymen and their like stay | no |

**Since 1 January, 10:00 UTC, `claude/cloud-we-fear2`:** those who have a spot and no road (`StayingFright`, one file for three keepers).

| Who | Where | What they do |
| --- | --- | --- |
| the scenes beside the road: camp, fields, fold, washing, fair, funeral | `WaysideLife` | the whole scene takes fright together, each runs his own way; the watch at a hanging stands, its crowd runs |
| the person a place is kept by (woodcutter, hermit ...) | `PoiPeopleView` | the same |
| who works at a place (the weir's fisher ...) | `PoiBodyStand` | the same |

They run to a door near by, else up to 30 m along ground one can walk with nothing in the way, and on if it comes nearer; where there is no way out they stay, afraid. When it has been gone for 12 s they **walk back the way they ran** and take up their work. While they are away the key finds nobody there. Nobody starts while he talks to them. Nothing is saved: after a load they stand at their spot, and take fright again if it is still there. Who got away is told of, as the road's people are (U's `BeastAlarm.told_of`). No notice on the screen: he sees it.

Picture: `stay_worker.jpg`, the weir's fisher before, (startled: the game's own camera had it), running, away, walking back, back at the work (llvmpipe, NOT GPU-verified; the plants' colours are the software renderer's).

**Not taken:** whoever stands in a town's or hamlet's own scenes (`StandIns` of the other lanes) and who has come in under a roof from the weather. `StandIns.lead(id, StayingFright.at(...), home, yaw)` does it in one line for whoever wants it.

## Proved
`test_we_beast_fear` 7 of 7 (2442 flights of ten kinds at seven hours go on from where they stopped, to the metre, a second flight too; planted) and `test_we_beast_fear_e2e` 20 of 20 (by day, over F5 and F9, a patrol, a house between, a door, pilgrims on the road, Belorgard's traffic, a cart, a pedlar out in the country; planted for the three ways of asking). **One look costs 6 us with no beast about and 22 us with one,** four times a second for each group near him.
