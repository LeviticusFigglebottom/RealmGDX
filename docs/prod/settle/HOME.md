# The player's home: a village of the country

Home is no longer one fixed place. It is a village that the town maker lays in the land the journey begins in
(`SettlementCity`), and it must hold what a first hour needs. Belorgard stays the home of the guided journey and of
every journey already begun.

## What it may not be without

`data/themes/fantasy/towns/town_life.json` "duties": shop, inn, smith, healer, temple, watch and stable in every
village; gaol and courthouse from a town upwards. A service with no building of its own is kept in its keeper's home.

## How homes differ

| Shape | What makes it |
|---|---|
| green | level land; houses round a long green |
| street | a road; one long street |
| round | level land; houses in a ring |
| terrace | a slope; streets along it, one above the other |
| quay | a river bank; the street runs along the water |
| street with keep, keep | a knoll, or the head of the street |
| green on the bank | a green with one side open to the water |
| cluster | no plan: lanes as they grew |

The rules are in `data/world/settlement_rules.json` "village_shapes"; the ground each one asks for is in
`data/world/region_rules.json` (hamlet seats).

## What it is built of

A people builds with what the land gives. `town_cultures.<people>.by_warmth` replaces a people's walls and roofs by the
warmth of the land (`SettlementPlanner.land_warmth`, from the land's own temperatures):

| Land | Hearthfolk walls | Hearthfolk roofs |
|---|---|---|
| frozen | heavy logs, planks | turf, bark, shingle |
| cool | plaster, ochre, rosewash | thatch, shingle |
| warm | limewash, ochre, dry stone, rosewash | tile |
| hot | limewashed clay, adobe, ochre | flat clay, tile |

A people without `by_warmth` builds as at home everywhere, because its houses are made for one climate (yurts, dome
houses). Rebuilt quarters follow the same table.

Open: houses that change form as well (thicker walls and small windows in the heat, steep roofs under snow), the civic
buildings, and Belorgard itself, which keeps its timber and thatch in every climate until this home replaces it.
