# Lane N: a month of honest work

Order: INBOX_N 2026-12-22 evening. Branch `claude/cloud-n-month`, on `claude/cloud-n-week`. Linux headless; NOT GPU-verified.

## What a month is now (`test_n_month_e2e`, 7/7)

New Journey, Needs: full, 150 copper, thirty days. Mornings at the mill race, afternoons at the face, in the wood or on the
strip. The hero is placed by code (the walked week is `test_n_mixed_week_e2e`); the cards' own choices do the rest.

| Day | What the work bought or brought |
| --- | --- |
| 1 | the mare (150) |
| 2-3 | a plot of land (120), the plans of a shopfront (40) |
| 4-7 | the dear week: the materials of the first stage; two nights in a blanket on his own ground |
| 8-14 | three more stages and the house stands; three promises to neighbours kept |
| 14-19 | a bed, a hearth, a chest, shelves, a workbench; the produce stall opens |
| 20-30 | about 90 copper a day from his own counter besides the work; 17 nights in his own bed |

He ends with 2687 copper. The first ten days' work brings 1392 copper, the last ten 1711 with the stall.

## What was built

**A neighbour's order** (`ValleyOrders`, `game/scenes/valley/n/valley_orders.gd`; data `land.json` `orders`;
`test_n_orders_e2e` 9/9). Every few days somebody of Belorgard, by name, leaves word with the produce buyer: what they
want, what for, by when, and the sum. It is paid at the good's worth with the stalls empty, and it is a good the player has
not been filling the stalls with: that is the reason for a second trade. It may be promised or turned down. A kept promise
raises that neighbour's opinion of the player, and some days later they tell him to his face what came of it. A broken one
is told and lowers it. Ten wishes, none again within five. One at a time. Saved with the land's record.
Planted: a sum at the glutted price (`N_ORDERS_PLANT=glut`), a chooser blind to the glut, half a measure in a save.

## Faults found by living it

1. **One measure of food fed a man for ever.** `ValleyLand._give` ignored negative amounts, so a meal from one's own grain,
   fish or meat, and grain fed to the hens, never left the pack. Cured (OR07).
2. **The building site's buy button spent the last copper**, and the builder slept on the road. It leaves a room and a meal
   (`ValleyHomestead.can_buy`), unless that would leave him unable to buy even one.
3. **At dusk the wait card did not offer first light** (13 hours; the bound was 12), so who had no money for a bed had to
   press the hour first.

## For the lead

- **After about day 20 there is nothing left on this ladder**, and the purse grows by 100 or more a day. What could take it
  up: a second plot or a bigger house, hands to hire, a share in a caravan, the boat, a wedding, a town office (X's standing).
- A horse costs nothing to keep.
- The default journey starts in autumn; a month does not see the season turn.

## Seen, not touched

- `test_w_fix_luxury_live` found no loop, but by reading: with trade perks that bring a buyer's price to three quarters, one
  unit bought and sold again may come out a copper ahead, because the purchase itself lifts the price. For SK and W. Not
  tried in play.

## For the PC to photograph

The buyer's card with a wish on it (New Journey, open the buyer's card once, sleep two or three nights, E at the market
cross by day): the words must fit at 16:9 and 21:9. The neighbour speaking to the player in the street three days after.
