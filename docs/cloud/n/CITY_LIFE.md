# The city's life (N, 24 December 2026)

Orders: lead 17:25 ET; FC's points (d) and (e), `fc/DESIGN.md`. Branch: `claude/cloud-n-city`, on `cloud-fc-plan` + Z's batch 3. It holds for every place of tier town and above, by role and record; no name, no fixed coordinate.

## 1. The day of the city in ten lines
1. **04:00** The bakers are at their ovens; else only the night watch is abroad, going from gate to square to gate.
2. **06:00** The dawn bell. Gates, smiths, stables and the market hall open; the watch changes.
3. **07:00 to 09:00** Shutters up, each trade at its own hour. On market day the villagers have come in by the gate.
4. **09:00 to 12:00** Court, bank, town hall and changer sit. The square is full on market day, thin on others.
5. **12:00** The noon bell. Those at work eat; the taverns open.
6. **14:00** The bakers go to bed. Theatre and arena open; people without a trade go there.
7. **17:00** The market packs up; the villagers go home by the gate they came in by.
8. **18:00** The trades shut. The dusk bell; lamps; the night watch takes over.
9. **18:00 to 01:00** Taverns, gaming house, theatre. The craft quarter lies quiet.
10. **01:00 to 04:00** Nobody but the watch and the sick-nurses. In war, unrest or siege this begins at 21:00.

## 2. What is there already, and is used
| There | Whose | What was missing on this tree |
|---|---|---|
| 47 kinds of house with keeper, shelf, acts, hours, prices for six crises | CT | **the people do not know the hours:** everybody works 7 to 18, so the baker stands before a shut shop at 15:00 and nobody is there at 04:00 |
| `TownRhythm`: market, rest and feast days, curfew, bells, watch posts, for any town | CT | read by the cards only. No resident does anything else on a market day, and bells ring in the home valley only |
| `SettlementCrowd`: people by the clock, 28 drawn at most, near ones only | b1, WE | the same day every day; weather and plague alone change it |
| The Chronicle's crises of a town, asked each hour (`TownLife.crises_at`) | CT | not seen in the street but for plague (WE), ruins and the siege's camp (FC) |
| Relief carts, dear bread and who says so | PR, N | told at home only |
| Guildhall, court, bank and changer, theatre, arena, library, noble house, all with acts | CT, W | to be found by the player in *this* city; to be proved by keys there |

## 3. The first five, in this order
1. **Everybody by the hours of his own trade.** One rule (`CityDay`) makes a resident's day from the house he works in and that house's hours; card and man agree. The watch has two shifts, and the night shift walks.
2. **Market day.** Stalls full, more people out, and true people of the nearest villages come in by the gate in the morning and leave by it in the afternoon; at home they are missed that day. What they bring is what their village makes, and it is cheaper that day.
3. **The bell** in the town he is in, heard, with its words: dawn, noon, dusk, curfew.
4. **The city's state in the street,** from the Chronicle's row each hour: hunger is a queue before the baker at dawn; war's curfew empties the streets for the watch; a siege puts the garrison at the gates and the rest indoors; a feast brings everyone to the square; the sick-house of a plague is WE's. Each has a price and one thing to do, by the acts there are.
5. **Quarters with prices and manners.** The same loaf is dearer in the rich quarter and the keeper asks what a man in such boots wants there; in the poor quarter it is cheap and he is asked for a coin.

Then: guild, court, theatre, changer each done by keys in the city; save in the city, a week away, back again.

## 3b. What stands of it (24 December, 23:55 UTC, `claude/cloud-n-city`)
| No. | State |
|---|---|
| 1 hours | in. A shop in a dwelling house is kept by its household; a hall nobody was given to has a keeper; in a cloudburst each goes into his own shop |
| 2 market day | in: 16 people of the three nearest villages, by name, in by the gate that looks toward their village, missed at home that day, home before the lamps. They sell nothing of their own yet: the stalls' prices are the Chronicle's (W) |
| 3 bell | in: the sound was AU's already, for the nearest town; now the words too, and on the eve of the market whose people come |
| 4 the city's state | in: hunger's line (stand in it, buy for all, push in front), curfew, siege, feast, crier (new crown, war, peace, a town taken; hear it, ask why), a house on fire (carry water). Plague is WE's |
| 5 quarters | in: 15 per cent dearer in the fine quarter, 8 cheaper in the poor, 5 outside; a line of manners each. A thing that is one of the market's goods never sells under the stalls, so nothing is earned by carrying it across the street |
| guild, court, changer, theatre | there (CT); one thing done in each by keys in Fenarfell |
**Also in:** the watch under a curfew tells him once and takes a fine an hour later.
**Not done:** whom a quest points at by the hour still goes by the plain day (`SettlementPlaces.where`); a horse market; carts of the villagers.

## 4. How it stays cheap
- A resident's day is still a pure function of clock, day and state. A change of day costs nothing at midnight: each is asked again when the round comes to him (16 a frame, as now).
- The caps stand: 28 drawn, 3 with a shadow. Visitors are residents of another list, not more bodies.
- Bound I hold myself to, headless: the crowd's tick no dearer than before by more than 0.3 ms. (I first wrote a tenth. Measured: 0.62 ms by the old day, 0.77 on a full market square, 26 drawn in both; more of them walk there and each has more neighbours to step round.)

## 5. What it needs of others
- **FC, WORLDGEN:** gates by `walls` rows with `gate` true and the square by `square`, as you wrote. A second square is found by its record as soon as there is one.
- **LEAD:** nothing to decide. What only a card can show (28 drawn in a full square, is that enough?) I list for your eye.
