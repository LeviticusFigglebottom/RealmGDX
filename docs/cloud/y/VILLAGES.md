# The towns down the road (cloud Y, INBOX 2026-12-22 18:05 point 3)

> **Not met by a player on the one tree today (2026-12-23).** `claude/one` shuts the roads to other towns while the country is off
> (`ValleyRoadTravel.roads_shut`, Z for QA audit 2 #2): another town was Belorgard under another name. This work takes that reason away
> for people, trade, trouble and words, not for the ground and the houses. Whether to open the roads again is the lead's decision: one line, `roads_shut`.
> On `cloud-z-all` 48e000a1 the roads are open and all of it is met. The test opens them by `rebuild_trips`.

With the wide country off (`REALM_REGION` unset, what every player has today) the wayfarers' waystone leads to three
other places of the roster. They are walked on the same ground as Belorgard. This note says what is met there now.
With the country on nothing here acts: the towns are places of one world, and lane CT's `TownIdentity` has them.

## Before and after

| | Before (AUDIT_3 #2, PLAY_2 R3-T4) | Now |
|---|---|---|
| Residents | Orin at the forge, Maelis, Tessa, Harl at the stalls, Captain Torwald on patrol | the same posts, kept by that town's own people (18 posts, 20 people and more), named from its culture |
| Stalls | "Maelis's Stall" under another price list | "Helga's Stall": its keeper is of the town, sells at the town's board, is a victim and a witness of its own |
| Talk | "How are things in Belorgard?" | "How are things in Wilimere?"; "I'm the best trader in Wilimere." |
| Waiting companions | Vespera, Alden, Bram, Maren, Hilda, Torin stand there too | at home only; who has joined comes along |
| Ser Aldric, Maud and Harrow's Stable, the Sunken Flagon's door, the realm's hall, houses for sale | all there | at home only. A room for the night is still asked for at the tavern door, a horse already with him is still ridden |
| Story people, villains' haunts | met on the anchors | at home only, and their tale is told of the home town |
| Shops of town life | Belorgard's keepers and shelves | the town's own keepers, shelves and friendships |
| District line on the HUD | "Belorgard Village" | "Zanigard Village" |
| A reason to go | a price | a sight, a person, a trade, a trouble |

## What is met

Coming in, the arrival card says what he sees, by the town's state in the live Chronicle (siege, famine, unrest, poor,
rich, plain), and who to ask for. By the road stands the town's own head, from 06:00 to 22:00:

| Roster place (seed 11) | Head | Stands at | Known by |
|---|---|---|---|
| `east_forest` (Zanigard) | woodreeve | (-33, 6) | saw pits, an oak with ribbons, a buyer with a long string |
| `north_upland` (Wilimere) | pit-warden, half deaf | (-20, -14) | the shaft bell, bad props, a lamp boy |
| `west_lakeland` (Uloholt) | ferry-elder | (-6, 14) | tar and eel, two brothers and one net, a bell at night |

E opens a card: who lives there and whose land it is (the live ruler, a real stall keeper by name), what is cheapest there
against home (the live price boards; nothing is sold on this card), the Chronicle's latest event of the town, and the
trouble. A trouble is chosen by the state (famine, unrest and siege have their own, else two plain ones in turn). It has
two or three answers that cost coin, goods or hours of the clock.

- **Consequence**: the head's regard (-5 to 5) changes the greeting: a seat kept, or "For you I hear nothing at all". Two
  days on he tells once what came of it, and for some answers gives one unit of goods. Grain given in a famine is the
  Chronicle's own relief (`perform_deed "deliver_grain"`).
- **Bounds**: at most 14 cp to gain (`rules.gain_max_cp`; the forge pays 26), never coin and thanks both, one trouble in four
  days a town. No price is touched and no good is sold.
- No two towns share a line: `test_onward_villages` VD1 compares every string.

## Where it lives

`game/world/wild/villages/`: `away_town.gd` (`AwayTown`: is this another town, who holds its posts), `valley_villages.gd`
(the ValleyLife provider `villages`), `villages_log.gd` (PLYR `villages`, per slot). Words: `data/surfacing/villages.json`.
Names: `SettlementPeople._name` (the culture's own rules), keyed by the seed, the settlement and the post. Whoever adds a named
person of Belorgard to the ground asks `AwayTown.is_away(host)` first.

## Proof

`game/tests/wild/test_onward_villages.gd` (full profile, about 10 minutes): New Journey by clicks, then W, E, the cards' buttons,
F5 and F9; two towns, home, and the first town again. Its survey (VW2, VW7, VW9) moves the body over a grid and reads every
prompt: that part is a survey, not play. By code: Bram's joining, and the two days that pass before VW8.
VW9 plants the old rule back (`AwayTown.planted_off`) and the same survey then finds Belorgard's people; VD2 plants eight
faults in the words.

Found by it and mended: after a trip (and by the same rebuild, not played, after a load) Esc in a talk opened the pause menu over the conversation and
the conversation never closed (`valley_pause_menu.gd`; seen too with the old rule planted back).

## For the PC to photograph (default start, seed 11, country off)

1. Zanigard, 12:00: the arrival card, then the woodreeve at (-33, 6) with the staff, seen from (-38, 3).
2. Wilimere, 12:00: the pit-warden at (-20, -14); then the five stalls from (0, -8): five strangers behind them.
3. Uloholt, 07:15: the ferry-elder at (-6, 14) with the pail; is she clear of the well at (-8, 6)?
4. Uloholt, 12:00: (2, -20) and the drill yard (34, 16): no Vespera, no Ser Aldric, no recruits in a line.
5. The stable's yard at the edge of town, any hour: no Maud, no prompt at the rail.
6. Home again: Vespera at (2, -20), Maud in her yard.

## Not proved, and known

- Never seen on a screen: the heads' bodies (`StandIns`) and the residents' new faces were not drawn headless.
- The ground, the houses and the map's drawing are still Belorgard's; only the names on them differ.
- Famine, unrest and siege words and troubles are checked as data (whole, bounded, distinct), not played.
- The healer's bench (Matron Edyth) answers at home only. Courting too: a sweetheart from another town could not come home.
- Drill-master, assize clerk and hooded man have no name and stand in every town with the same face.
- The levy, the fever and the war band's musters still speak of the home town's people when they begin while he is away.
- The first-day guide's next step still points at the home town's places while he is away.
