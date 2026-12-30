# Cloud U: the seat of the realm and the nearest city

The lead's words: "at home, on signposts and from travellers he hears where the nearest city and the realm's seat lie and why one goes there. True by the
Chronicle; where the country has none, nobody says there is one."

One helper answers for everybody: `SeatWays` (`game/world/realm/seat_ways.gd`). Words: `data/themes/fantasy/realm/seat_words.json` (registry `themes.realm.seat_words`).

## What is true
| | |
| --- | --- |
| the seat | the capital of the living realm that holds the town he is in (on the road: the town nearest to him), while that realm still holds it and people live there |
| the nearest city | a place the Chronicle counts as one (`tier` 3 or more). In the walked country its ground must be built as a city too. One he can walk to comes before one with no ground here |
| the way, in the country | the quarter and the distance from where he is |
| the way, beyond it | the quarter by its bearing from home (as the fingerposts have it), and the side on which the road leaves: the gate the Chronicle's own caravans take (`RoadRoutes.gate_toward`) |
| what draws one there | that the ruler sits there, if it is the seat. A courthouse, a counting house, a market hall in a town of this country only where TownLife keeps one; beyond it only where the Chronicle's own plan of the place has the house standing |

Nobody's town, a fallen realm, a seat another realm took, a dead town, a world without a city: nothing is said.

## Where he meets it
- **Travellers**: "Ask the way" adds one sentence, the seat to one, the city to the next, in other words each time.
- **Fingerposts**: read by the key. The arm that leads there names them in small letters. It is worked out as he reads: no post, arm or plan is changed, so a
  journey already begun has it too, and it follows the Chronicle when a realm falls.
- **Notice boards**: Belorgard's and those of the country towns have a row for each.
- **Keepers** of the country towns, asked about their town.

Nothing is saved.

## Tests
`test_seat_ways` (pure, and ten worlds of the real Chronicle in five presets), `test_seat_told` (New Journey: board, post, two travellers, a country board, a keeper;
`-- seed=9 preset=frontier_colonies` is a world without a city).
