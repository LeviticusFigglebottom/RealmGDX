# Lane N: a share in a cart

Order: INBOX_N 2026-12-23 00:00 ET, (1)b. Branch `claude/cloud-n-cart`. Linux headless; NOT GPU-verified.

## What the player meets

**The loader's stand** by the east highroad, where the road leaves town (about (35, 3, 6)), by day: "[E] Send goods with the
cart". Two carts take another man's goods.

| | Tessa Merrow's cart | The town's caravan |
| --- | --- | --- |
| goes | every fourth day at noon, round the valley's hamlets by turns | when and where the Chronicle sends it; it loads for half a day |
| home | after the real distance at a laden cart's pace and an afternoon's trading | when the Chronicle brings it home |
| late | a storm keeps it in the yard; men stop it on the highroad | the Chronicle's own hold-ups (snow, a host, brigands, beasts), in the news' words |
| lost | never wholly: men take a third | the Chronicle's `CaravanLost`: the load on the way out, the purse on the way home |

How often the town's caravan loads is the Chronicle's business: in forty days of New Journey 13 times on seed 11, 8 on seed 1
(none between day 3 and day 25), never on seed 3. Tessa's cart always goes.

He loads his own goods, or puts in coin, which buys goods at the market here (so they grow dear by it). The card says
what the lot would fetch there and here, the day, the way back, and the road in one word. The load is sold at that
town's board, each unit for less than the last, as far as the town's purse goes; its stalls are the fuller for it, by the
same ledger the waystone's price word reads. A tenth is the carriage. The coin and what was not sold wait at the stand,
the loader tells how it went, and Tessa Merrow says a word of her own when they next meet in the street.

**Walking with it.** On the morning it leaves he may walk out beside it: the highroad's own cart sets out from the town's end,
and he keeps beside it for ninety metres. Whoever waits for this cart steps out after forty: two men, and the cart stands
until it is decided. Beaten, they are gone and the load is safe. If he runs or falls, they take their third. If nobody
walks with it, they take it unseen. For the town's caravan the stretch walked is the Chronicle's own escort deed.

## What is drawn and what is not

One draw a departure, from the world's seed and the day, whoever looks: do men wait for Tessa's cart? Its chance is the road
danger the waystone reads (siege, famine and unrest there), more for a dear load, halved once the outlaws' camp is
cleared. Everything else is read from the world.

## Bounds (`test_n_share_unit`)

A man who only puts coin on every cart that pays earns 4 to 44 copper a day over 120 days (three worlds); an honest day of
mixed work is 166. Room is ten measures, coin buys six at most, and a town's purse holds 600.

## Proof

- `test_n_share_unit` 13/13: rules, the Chronicle's record read right, the save, the bound; four planted faults caught.
- `test_n_share_e2e` 15/15, two New Journeys by E, card buttons, the sword and F5/F9 (N_SHARE=tessa | caravan for one of them).
  Code places the hero, fills the pack, keeps his health up in the fight and says whether men wait. Planted
  (N_SHARE_PLANT=blind): SH09 and SH10 red.
- Neighbours: released saves 50/50, land e2e 45/45, copper ahead 6/6, valley life 17/17, `test_road_life_journey`,
  `test_z_e_rule` and `test_z_belorgard_fit` exit 0, `test_ws7_economy` 57/57.

`test_ws7_economy` was red (56/57) from the copper-ahead change, not from the carts: a price the board had just set was not
yet the path's mean. `ValleyLand.price_path` now takes it at once.

## For the PC to photograph

1. The stand by day, New Journey, (35, 3, 6), from the road: crates, sack, barrel, the loader; does it stand clear of the highroad?
2. Its card with cloth and stone in the pack, at 16:9 and 21:9, once with the town's caravan loading as well.
3. On a leaving day at about 07:00, "Walk out beside Tessa's cart": the cart appears at the town's end of the highroad,
   some nine metres from the stand. Is it seen to jump there? If so, it should come out of the yard behind a wall.
4. Forty metres on: two men before the mule, the cart standing, the fight beside it.

## Seen, not touched

- A town's caravan on the road is drawn as one of the highroad's three carts; who meets it outside the walk sees it go to and fro.
- With the country on, the walk ends at the highroad's stretch as well; he does not go all the way with it.
