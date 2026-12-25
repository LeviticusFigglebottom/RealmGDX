# Three purses over ten days (cloud W, 25 December, 20:50 UTC)

The lead's question: a man who trades, one who fights, one who runs errands: does each reach one of the things worth wanting (`WORTH_WANTING.md`, 160 to 600 copper) by the third evening?
**Trader and errand man: yes. Fighter: yes, once he sells what he carries out.** The errand man stops there: after the third day errands bring him little more than his bed.

| Who | Begins with | Evening 1 | Evening 2 | Evening 3 | Evening 10 | Clear a day | Reaches by evening 3 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Trader, seed 1 | 225 | 440 | 537 | 566 | 815 | +59 | anything but a boat or a millstone |
| Trader, seed 2 | 225 | 290 | 434 | 616 | 668 | +44 | anything |
| Trader, seed 3 | 225 | 229 | 509 | 554 | 671 | +45 | anything but a share for 600 |
| Errands, seed 1 | 225 | 255 | 307 | **353** | 401 | +18 | what costs up to 300 (on seed 1: the oiled coat) |
| Errands, seed 2 | 225 | 269 | 331 | **346** | 447 | +22 | what costs up to 340 |
| Fighter, one hold (seed 1, slot 1) | 150 | 251 | | | | +101 in coin | not measured further |
| Fighter, one den (seed 1, slot 2) | 150 | 248, and things worth 332 | | | | +98 in coin | 580 after ONE den: anything but a share |

**How each was measured**
- **Trader:** ten days by keys, `TRADING_DAYS.md` (batch 10's join, not run again today).
- **Errands:** `probe_w_errand_purse` (no test, no keys): what the guild, the temple and the lord ask, the board's fetching and the villages' letters, done by the books' own calls, the way by the road post's hours, bed and board 19. Seeds 1 and 2;
  seed 3 was not run.
- **Fighter:** QA's dungeon bot (`pt_delve2.gd` on `claude/cloud-qa-b10b`), one place each, no fall. The 332 is what smith and market would give for all of it at their first price. **Ten days of a fighter were NOT played:** how many dungeons a day holds, what healing and
  mending cost, and whether the keepers' purses hold for a second load is open.

## What it says
1. **An errand pays 12 to 33 copper, not 75.** The "good errand" of 75 that my bounds go by is a day at the forge. The nine jobs of guild, temple and lord are worth 148 together, are done by the third day and never come again; then one letter every day or two (20 to 35), half a
   day's ride for the price of a bed.
2. **One den is worth more than three days of trade,** by its things rather than its coin: five of eleven were daggers of the dead at 35 to 41 each.
3. **My advice, not built:** the villages' letters at 35 to 60 instead of 20 to 35 (`hamlets/matters.json`, `money.errand`), which makes about +30 a day; and what the dead carried sold at half, as DB and I would have to settle (`ItemTrade.pays`).
