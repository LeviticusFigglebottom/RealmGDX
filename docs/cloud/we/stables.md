# WE: horses in every town

Branch `claude/cloud-we-stables`. WIP. Rules `game/mounts/stable_yard.gd` (pure), the walked half `game/world/townlife/parts/town_stables.gd`,
numbers `data/ai/horse_goods.json` `yards`, words `themes/fantasy/towns/stables.json` and `realm/horses.json` `yard`.

## What a player meets
| Where | What |
|---|---|
| A stable in any village, town or city of the country; an inn where the place has no stable | Two to six horses (one at an inn), two more on the steppe. Each stays some weeks. They stand in the open near the door while the house is open (four at most are drawn) |
| E beside them, or "Look over the horses" on the stable's card | The keeper tells breed, age and fault. Buy; borrow for a week against a pledge (none from thirty points of friendship on); give back; sell his own; have her shod |
| War and siege | The levy leaves the one worth least, dearer, and nobody lends her. A famine: two at most, cheap |
| Seasons | Dear in spring, cheap in autumn |
| People and land | Nine breeds. New: well country mare (wellfolk), dyke pony (fenfolk), pit pony (forgefolk), hedge pony (hedgefolk). The canopy kin breed none. All share one body today |
| A hamlet | In six of ten one old mare by a house; in half of those her owner would part with her |
| Left in care | A row for each of his horses, no longer for Bramble alone. That stable is then her home: her slate is paid there, and there she walks when nobody feeds her |
| A loan not returned | A word on the day, another a day later; after two days of grace she is fetched, never from under him or within 40 m, and the pledge is gone |
| Oats and shoes from the shelf | Now feed and shoe the horse that stands with him; without one the row is shut and says why |

Her id says what she is (breed, coat, name, fault, years), so a save needs no list of horses. Names and marks in the theme may only be added at the lists' ends.

## Not done, not proved
- The country only: with the wide country off, the other towns on the valley's ground have no yard.
- Nobody has seen it drawn. The hamlet's mare, a late loan, selling, shoeing and walking home elsewhere have not been played.
- `own_life.json` still says "at Harrow's Stable" of every horse (lane X).
