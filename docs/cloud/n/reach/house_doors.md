# Lane N: how the doors of the houses stand, by the hour

Branch `claude/cloud-n-doors`. Linux headless; NOT GPU-verified. Order: INBOX_N, 1 January, 00:55 UTC, 2. CREATURES' film showed a town house wide open and lit at 23:00.
ROOMS builds and turns the leaf; here is who has a reason to open it.

## The call
`HouseDoors.of(lv).near(pos)` each frame: `{id -> row}` of the houses within 45 m. `leaf(id)` for one. `day(id)` for its 24 hours beforehand.

| In a row | |
| --- | --- |
| `leaf` | `open` it stands open. `latch` it is shut and gives way to anybody who goes in. `bar` it is shut and gives way to its own people only |
| `yields` | whether it gives way to the player of this screen: not barred, or his own house, or he is inside. **Ask this before the leaf stops his body** |
| `passing` | `[{key, way: "in" or "out", at}]`: who of its people is at the doorway now, on his way through. Open the leaf while this is not empty, whatever `leaf` says, and shut it after |
| `why` | `trade`, `weather`, `cold`, `shut`, `rest`, `curfew`, `someone_home`, `nobody_home`, `night`, `resting`, `empty`, `mine`, `held` |
| `door`, `out`, `w`, `h` | the sill's middle, the way out, the doorway's size (m) |

`id`: in Belorgard the house's site (`cottage_nw`, `smithy` ...), in the country the building's id.

## The rule (`data/world/house_doors.json`, `HouseDoors.rule`)
1. A door **stands open** for a reason only: a trade that wants light, air or customers, while it is open, by day, in dry weather. In winter only the hot trades (smith, baker, potter ...).
2. Every other open house is **on the latch**: bank, goldsmith, inn, a home while somebody is in by day.
3. **Barred**: a home from nine to six; a home in the country with nobody in; a trade outside its hours, on the day of rest, under a curfew; a house for sale; his own under a notice for upkeep.
4. Nobody is locked out of his own bed or shut in: its people pass at any hour (`passing`), his own house yields to him, and from within every door yields.

It asks those who know already (`TownLife.is_open_now`, `SettlementDoors.open_for`, `HomeVisits`, `ValleyHomes`), so a door says what the card at it says. A test holds the two together.

## For ROOMS
- The card at a barred door stays the way in for a thief in Belorgard ("Go in, quietly", a trespass): it sets him down within, where `yields` is true.
- The Flagon's door is `FlagonDoor`'s and is not in the list, nor are `council` rooms and the barns without a doorway.
- `ValleyHouseRoom._shut` hangs a leaf of its own in a house for sale or under notice. With yours it can go: the same two cases are `bar` here.

## Proof (1 January, on `cloud-z-p4` cbfbd58e7c)
`test_n_house_doors`, seed 1, from New Journey, in Belorgard and in Belabrook: 7 of 7. HARNESS: set down there, the hours passed by code, the purse filled, the step into a barred house by code.
| Row | |
| --- | --- |
| HD1 | the rule by itself, twelve cases |
| HD2, HD3 | at 23:00 nothing stands open and every sleeping house is barred; at 10:00 fourteen trades' doors stand open, and no door says another thing than its card |
| HD4 | nine times somebody went in or came out, by the running clock at noon and at six: each time named at that door while he did |
| HD5, HD6 | the empty house barred until it is his, then yielding at any hour; whoever is in a house by night is not shut in |
| HD7 | the day told beforehand is the day as it comes |
Planted: `wide` (as it was) five rows red; `locked_out` two rows red. **Not seen:** a leaf; there is none yet. Seed 1 only.
