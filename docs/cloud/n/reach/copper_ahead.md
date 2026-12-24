# Lane N: a copper ahead (bought and sold again at the same stall)

Order: INBOX_N 2026-12-23 00:00 ET, "first". Linux headless.

**Proved.** `test_n_copper_ahead` plays the real price functions and the real glut steps over 51840 cases (every good, five
boards, every state of the stalls, the council's relief, the trade perks, one by one and as a lot). The rule as it was
gained in 23804 of them. The worst: five of luxury bought out of a glut and sold again, 354 copper ahead, with the buying
perk and the council's tariff relief. With no perk at all, the council's full relief alone was enough.

**Why.** Three things together:
1. the selling price was held against what he would pay BEFORE the purchase, but the purchase itself lifts the board;
2. the bound was dropped whenever it fell under the stall's plain payout, which is where stacked buying perks put it;
3. a unit bought and a unit sold moved the board by different steps, so going to and fro ended on a better price; and a lot
   was bought wholly at its first unit's price.

**Cured in one place**, `ValleySurfaces` (`_ask`, `_bid`, `lot_cost`, `lot_payout`, `lot_within`), with one step for the
glut both ways (`ValleyLand.glut_step`, read by the price and by the ledger alike):
- what a slot pays for a unit is over what the stall would pay anybody for it once he has it;
- what a perk adds to a selling price stays under what he would pay to have the unit back;
- a unit bought out of a glut, or sold into a dearth, goes back over the prices it came by;
- a lot costs what its units cost one by one (the building site and the counter's stock buy lots).

**What it changes for the player:** nothing without perks and relief, but for luxury bought out of a deep glut. Stacked
buying perks give at most about 21 % off instead of 25 %. Perks still pay on their own side and cost nothing on the other
(PERK). A lot of ten stone for the house costs a little more than ten times the first one.

**Not closed:** two players of one session, one with the buying and one with the selling perk, passing goods between them.
Co-operative play comes after the slice.
