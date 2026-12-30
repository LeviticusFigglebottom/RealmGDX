# What the PC should photograph and judge (cloud CT, town life)

Everything here was checked headless only (llvmpipe / NOT GPU-verified, and no picture was taken): the businesses
are interaction spots with a card; nothing was added to the voxel world. Each spot needs the PC lanes' eye and,
for most, a thing to look at (below, "the look wanted").

New Journey, seed 11, old_empire. The valley opens at 18:00. World positions are metres (x, z); the spot is where
the prompt appears (3.2 m reach).

| # | Business (Belorgard) | Spot (x, z) | Landmark it hangs off | When | Steps | The look wanted |
|---|---|---|---|---|---|---|
| 1 | General shop | (0.5, -23.0) | market cross + (6.5, -1) | 18:00 (shut) and 07:30 (open) | walk east of the cross; face the spot; the prompt says shut at dusk, "Shop at ..." in the morning; press E, Buy | a stall or shop front with a hanging sign, rope coils, a lamp; shutters closed at night, open by day |
| 2 | Inn (the Flagon's taproom) | (-19.0, -19.25) | tavern + (4, 4) | 18:30 | go in at the Flagon's door; face the counter; E; Buy "a common bed"; the night passes, autosave "<inn name>" | a counter or keeper's hatch inside the Flagon, distinct from the door's old "Rest at the Tavern" spot 7 m away: check the two prompts do not fight |
| 3 | Smith (the smithy's yard) | (17.5, 11.0) | smithy + (-4.5, -5) | 10:00 | stand in the yard away from the forge (the forge's own "Work at the Smithy" is within 6.5 m of the forge itself) | a rack of tools and horseshoes, a quench barrel; must read as "the smith's counter", not the forge |
| 4 | Bakery | (23.0, -22.5) | granary + (-5, 3.5) | 05:00-13:00 | E at dawn; the "bean in the cake" act | an oven mouth or bread board by the granary; smoke at dawn |
| 5 | Stable | (106.0, 18.0) | farmland barn + (-6, 0) | 09:00 | E; the race bet | hay, a trough, a horse or two tied up |
| 6 | Temple | (88.0, -13.0) | wayside shrine + (0, 3) | 07:00-19:00; the night vigil after dark | E; Pray | candles, a collection box, the shrine's priest standing by |
| 7 | Guard tower | (39.0, 10.0) | training yard + (5, -6) | any hour; the night watch at 21:00 | E; "Stand a night watch" | a watch post or ladder to a platform; a brazier at night |

Also to judge:
- Bells: the dawn, noon, dusk (and curfew in war) bells are HUD toasts in Belorgard; one each, not a stream.
- The card itself for one business of each part: a bank (deposit page), the arena (the bill, a bout's rounds), a
  business you own (the week's ledger). Region on (`REALM_REGION=1`) for a bank or an arena; seed 11 has only
  hamlets near Belorgard, so these are reached in the walked world only when a town is near (towns lane).
- A business's name, keeper and greeting are words in `data/themes/fantasy/towns/kinds/*.json`: read a few cards for
  tone.

## Market day: three traders from away (SP A110)
- **When and where:** any new journey, the seventh day of a week (the valley clock's `market_day_offset` 6), 09:00 to 11:00, Belorgard's square. In a debug build pass the
  days with the wait key and the inn; the evening before, the inn's card names who comes.
- **From:** the lane where a new journey begins, looking at the fountain (the banners should be seen from there); then 5 m before each stall at eye height.
- **The look wanted:** each stall told from the others by its table's load before one reads its name: spice twists and sacks; ribbons on a pole and mirrors on a string; rolled maps
  in a quiver; heaped southern fruit; a board of clay birds. Today they are a table, a basket or a crate, and a banner out of the shared prop set, with a merchant behind.
- Seen here only as llvmpipe / NOT GPU-verified: they stand on the setts round the fountain, facing the walk, clear of the town's own stalls.

## A stall of one's own (spec rows A40, V109)
- **How:** any new journey with 400 coppers and more; the general shop's card, "Rent a frontage to open a business of your own", cookshop. Then its own card, "Look over your business", staff, hire.
- **Where and when:** x -12, z -19, by the market cross, facing -x; once with nobody hired, once at noon with a hand hired. All eight kinds that can be founded put other goods out (`own.json`, `found.stand`).
- **The look wanted:** one sees from across the square that this is a stall and what it sells, and whether somebody minds it. Not judged here at all.

## The board of a country square
- **Where and when:** The Old Empire, seed 1, Draunbrook (the village by the first road), noon; the board stands at the edge of its square, facing in. Key at it, then "Where do I find...", then a house: the pin on the compass.
- **The look wanted:** the prompt is met by who walks across the square; eight rows with their hints fit the card without scrolling at 1080 lines; the pin's name is read on the map. Not seen here on any card.

## What a country town is proud of (`PRIDES.md`)
- **Where and when:** any new journey with the near country, noon, each of its places; `PRIDES.md` has which town of seeds 1 to 3 has what, and how far it stands from the middle of the square. First from the road, where the first houses are passed; then from five metres.
- **The look wanted:** one asks oneself "what is that?" from the edge of the square and knows it at five metres. The beasts (goat, pig, dog, crow, cock) stand on their steps, straw, stone and perches, not in them and not above them, and move a little. Nothing stands in a door, on a stall or in the way of the carts.
- **Heard:** the ringing stone, the cracked bell, the chain, the bees and the still have a sound when he does something there; the stone should carry over the square.
- `game/tests/townlife/pride_look.gd` takes the same four views of each (`--give=` puts any of the 26 on a square).
